import 'package:flutter/material.dart';
import 'dart:io';
import 'package:easy_stepper/easy_stepper.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import '../utils/file_utils.dart';
import '../services/native_bridge.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../utils/ui_utils.dart';
import '../models/migration_step.dart';
import '../widgets/migration_widgets.dart' as migration_widgets;

class WhatsAppMigrationPage extends StatefulWidget {
  final bool isRestore;
  const WhatsAppMigrationPage({super.key, required this.isRestore});

  @override
  State<WhatsAppMigrationPage> createState() => _WhatsAppMigrationPageState();
}

class _WhatsAppMigrationPageState extends State<WhatsAppMigrationPage> {
  int _currentStep = 0;
  bool _isProcessing = false;
  String _statusMessage = '';
  String _errorMessage = '';
  bool _stepCompleted = false;

  late final List<MigrationStep> _steps;

  @override
  void initState() {
    super.initState();
    _steps = widget.isRestore ? _getRestoreSteps() : _getBackupSteps();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showConsentDialog();
    });
  }

  List<MigrationStep> _getBackupSteps() {
    return [
      MigrationStep(
        title: 'Lockdown',
        icon: Icons.signal_wifi_off_outlined,
        description:
            'Disable Wi-Fi and Mobile Data to ensure database consistency during migration.',
        actionLabel: 'CHECK NETWORK',
        action: _runStepNetworkLockdown,
      ),
      MigrationStep(
        title: 'Initial Backup',
        icon: Icons.backup_outlined,
        description: 'Manual chat backup from within WhatsApp.',
        actionLabel: 'OPEN WHATSAPP',
        action: () async {
          await InstalledApps.startApp(AppConstants.whatsappPackageName);
          setState(() => _stepCompleted = true);
        },
      ),
      MigrationStep(
        title: 'Compression',
        icon: Icons.archive_outlined,
        description: 'Safely packaging WhatsApp data into a ZIP.',
        actionLabel: 'COMPRESS DATA',
        action: _runBackupStepCompress,
      ),
      MigrationStep(
        title: 'Verification',
        icon: Icons.verified_outlined,
        description: 'Validating the compressed archive integrity.',
        actionLabel: 'VERIFY INTEGRITY',
        action: _runBackupStepVerify,
      ),
      MigrationStep(
        title: 'Clean Up',
        icon: Icons.delete_sweep_outlined,
        description: 'Removing redundant data and uninstalling.',
        actionLabel: 'DELETE & UNINSTALL',
        action: _runBackupStepDelete,
      ),
    ];
  }

  List<MigrationStep> _getRestoreSteps() {
    return [
      MigrationStep(
        title: 'Lockdown',
        icon: Icons.signal_wifi_off_outlined,
        description:
            'Maintain offline status to prevent sync conflicts during extraction.',
        actionLabel: 'CHECK NETWORK',
        action: _runStepNetworkLockdown,
      ),
      MigrationStep(
        title: 'Verify Zip',
        icon: Icons.file_present_outlined,
        description: 'Checking if the backup archive exists and ensuring data integrity.',
        actionLabel: 'VERIFY ZIP',
        action: _runRestoreStepVerify,
      ),
      MigrationStep(
        title: 'Decompression',
        icon: Icons.unarchive_outlined,
        description: 'Restoring data to the Android filesystem.',
        actionLabel: 'DECOMPRESS DATA',
        action: _runRestoreStepDecompress,
      ),
      MigrationStep(
        title: 'Installation',
        icon: Icons.install_mobile_outlined,
        description: 'Reinstalling and restoring from local backup.',
        actionLabel: 'INSTALL WHATSAPP',
        action: () async {
          await launchUrl(
            Uri.parse(
              'https://play.google.com/store/apps/details?id=${AppConstants.whatsappPackageName}',
            ),
            mode: LaunchMode.externalApplication,
          );
          if (mounted) setState(() => _stepCompleted = true);
        },
      ),
    ];
  }

  Future<void> _runStepNetworkLockdown() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Checking connection status...';
      _errorMessage = '';
    });

    final result = await Connectivity().checkConnectivity();
    if (result.contains(ConnectivityResult.mobile) ||
        result.contains(ConnectivityResult.wifi)) {
      setState(() {
        _isProcessing = false;
        _statusMessage = '';
        _errorMessage =
            'Network is active. Please disable Wi-Fi and Mobile Data to proceed.';
      });
    } else {
      setState(() {
        _isProcessing = false;
        _statusMessage = 'Device is Offline. Safe to proceed.';
        _stepCompleted = true;
      });
    }
  }

  void _nextStep() {
    if (_currentStep < _steps.length - 1) {
      setState(() {
        _currentStep++;
        _errorMessage = '';
        _statusMessage = '';
        _stepCompleted = false;
      });
    } else {
      setState(() {
        _currentStep = _steps.length;
        _statusMessage = 'Sequence Completed Successfully!';
      });
    }
  }

  Future<String> _getWaFolder() async {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    final sdkInt = androidInfo.version.sdkInt;

    if (sdkInt >= 30) {
      return '/storage/emulated/0/Android/media/${AppConstants.whatsappPackageName}/WhatsApp';
    }
    return '/storage/emulated/0/WhatsApp';
  }

  Future<void> _handleOperation(
    Future<void> Function() operation,
    String initialStatus,
  ) async {
    setState(() {
      _isProcessing = true;
      _statusMessage = initialStatus;
      _errorMessage = '';
    });
    try {
      await operation();
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _stepCompleted = true;
          _statusMessage = 'Success. Ready for next phase.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMessage = '';
          _errorMessage = UIUtils.formatError(e);
        });
      }
    }
  }

  Future<void> _runBackupStepCompress() async {
    await _handleOperation(() async {
      final waPath = await _getWaFolder();
      if (!Directory(waPath).existsSync()) {
        throw Exception(
          'WhatsApp data not found at $waPath. Ensure you have backed up within WhatsApp first.',
        );
      }
      final size = await FileUtils.getFolderSize(Directory(waPath));

      setState(() => _statusMessage = 'Checking storage availability...');
      final storageInfo = await NativeBridge.getStorageInfo();
      final avail = storageInfo['availStorage'] as int;
      if (avail < size * 2) {
        throw Exception(
          'Insufficient storage. Need ${(size * 2 / 1024 / 1024).toStringAsFixed(1)} MB.',
        );
      }

      setState(() => _statusMessage = 'Archiving Data (0% Compression)...');
      await FileUtils.zipFolder(waPath, AppConstants.whatsappBackupZipPath);
    }, 'Calculating size...');
  }

  Future<void> _runBackupStepVerify() async {
    await _handleOperation(() async {
      await FileUtils.verifyZip(AppConstants.whatsappBackupZipPath);
    }, 'Verifying integrity...');
  }

  Future<void> _runBackupStepDelete() async {
    await _handleOperation(() async {
      final waPath = await _getWaFolder();
      if (Directory(waPath).existsSync()) {
        await FileUtils.deleteFolderTree(Directory(waPath));
      }
      setState(() => _statusMessage = 'Uninstalling WhatsApp...');
      await NativeBridge.uninstallApp(AppConstants.whatsappPackageName);
    }, 'Deleting original folder...');
  }

  Future<void> _runRestoreStepVerify() async {
    await _handleOperation(() async {
      if (!File(AppConstants.whatsappBackupZipPath).existsSync()) {
        throw Exception('Backup Zip not found at storage root.');
      }
      await FileUtils.verifyZip(AppConstants.whatsappBackupZipPath);
    }, 'Checking archive...');
  }

  Future<void> _runRestoreStepDecompress() async {
    await _handleOperation(() async {
      final zipFile = File(AppConstants.whatsappBackupZipPath);
      final size = await zipFile.length();

      final storageInfo = await NativeBridge.getStorageInfo();
      if (storageInfo['availStorage'] < size * 2) {
        throw Exception('Insufficient storage for extraction.');
      }

      final waPath = await _getWaFolder();
      final waDir = Directory(waPath);

      if (!waDir.parent.existsSync()) {
        await waDir.parent.create(recursive: true);
      }

      setState(() => _statusMessage = 'Extracting media & databases...');
      await FileUtils.unzipFolder(AppConstants.whatsappBackupZipPath, waPath);
    }, 'Preparing extraction...');
  }

  void _showConsentDialog() {
    showGlassDialog(
      context: context,
      title: 'WhatsApp Migration',
      content: const Text(
        'This utility requires explicit user action at each step to ensure safety. Proceed with extreme caution.',
        style: TextStyle(fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Navigator.pop(context);
          },
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'PROCEED',
            style: TextStyle(color: AppTheme.cyanNeon),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isRestore ? 'Restore Engine' : 'Backup Engine'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          EasyStepper(
            activeStep: _currentStep,
            lineStyle: const LineStyle(
              lineLength: 40,
              lineType: LineType.normal,
              defaultLineColor: Colors.white12,
              finishedLineColor: AppTheme.successGreen,
            ),
            activeStepTextColor: AppTheme.cyanNeon,
            activeStepIconColor: AppTheme.cyanNeon,
            activeStepBackgroundColor: Colors.white12,
            finishedStepTextColor: AppTheme.successGreen,
            finishedStepIconColor: AppTheme.successGreen,
            finishedStepBackgroundColor: Colors.white12,
            unreachedStepTextColor: Colors.white24,
            unreachedStepIconColor: Colors.white24,
            unreachedStepBackgroundColor: Colors.white12,
            internalPadding: 0,
            showLoadingAnimation: false,
            stepRadius: 15,
            showStepBorder: false,
            steps:
                _steps
                    .map(
                      (s) => EasyStep(icon: Icon(s.icon), title: s.title),
                    )
                    .toList(),
            onStepReached: (index) {},
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (_currentStep < _steps.length) ...[
                    migration_widgets.StepCard(
                      index: _currentStep,
                      step: _steps[_currentStep],
                      isProcessing: _isProcessing,
                      stepCompleted: _stepCompleted,
                      onNext: _nextStep,
                    ),
                  ] else ...[
                    migration_widgets.CompletionCard(
                      isRestore: widget.isRestore,
                      onReturn: () => Navigator.pop(context),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_statusMessage.isNotEmpty) _buildStatusMessage(),
                  if (_errorMessage.isNotEmpty) _buildErrorMessage(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusMessage() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Text(
        _statusMessage,
        style: const TextStyle(
          color: AppTheme.cyanNeon,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.alertRed.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.alertRed.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.alertRed),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage,
              style: const TextStyle(color: AppTheme.alertRed, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/app_info.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:setupsync/core/constants.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/neon_button.dart';
import '../services/native_bridge.dart';
import '../services/activity_service.dart';
import 'progress_page.dart';
import 'dart:async';
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import '../services/backup_service.dart';
import '../services/log_service.dart';
import '../utils/ui_utils.dart';
import '../services/root_service.dart';

class ApplicationSelectionPage extends ConsumerStatefulWidget {
  const ApplicationSelectionPage({super.key});

  @override
  ConsumerState<ApplicationSelectionPage> createState() =>
      _ApplicationSelectionPageState();
}

class _ApplicationSelectionPageState
    extends ConsumerState<ApplicationSelectionPage> {
  List<AppInfo> _apps = [];
  Set<String> _selectedPackages = {};
  bool _loading = true;
  String _filter = '';
  bool _showSystemApps = false;
  bool _isRooted = false;

  @override
  void initState() {
    super.initState();
    _fetchApps();
  }

  Future<void> _fetchApps() async {
    _isRooted = ref.read(rootStatusProvider);
    setState(() => _loading = true);
    try {
      final apps = await InstalledApps.getInstalledApps(
        excludeSystemApps: !_showSystemApps,
        withIcon: true,
      ).timeout(const Duration(seconds: 15));

      if (mounted) {
        setState(() {
          _apps = apps;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading apps: ${e.toString()}')),
        );
      }
    }
  }

  void _runBackup(Map<String, bool> dataSettings) {
    if (_selectedPackages.isEmpty) return;

    final sessionId = 'app_backup_${DateTime.now().millisecondsSinceEpoch}';
    final progressController = StreamController<ProgressUpdate>();

    bool isCancelled = false;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressPage(
          title: 'App Backup',
          progressStream: progressController.stream,
          sessionId: sessionId,
          onCancel: () {
            isCancelled = true;
          },
        ),
      ),
    );

    Future.microtask(() async {
      final container = ProviderScope.containerOf(context, listen: false);
      final logNotifier = container.read(
        sessionLogsProvider(sessionId).notifier,
      );

      try {
        await Permission.storage.request();
        await Permission.manageExternalStorage.request();

        LogService.startSession(sessionId);
        logNotifier.add('Initializing App Backup...', level: 'INFO');
        logNotifier.add(
          'Preparing ${_selectedPackages.length} apps for backup...',
          level: 'DEBUG',
        );

        final List<String> packages = _selectedPackages.toList();

        progressController.add(
          ProgressUpdate(
            currentItem: 'BACKUP INITIALIZING...',
            currentProgress: 0.1,
            overallProgress: 0.0,
          ),
        );

        logNotifier.add(
          'Handing over package list to native extraction engine...',
          level: 'INFO',
        );

        final List<Map<String, dynamic>> configurations = _selectedPackages
            .map(
              (pkg) => {
                'package': pkg,
                'includeData': dataSettings[pkg] ?? false,
              },
            )
            .toList();

        final rawResult = await NativeBridge.backupApps(configurations);
        final List<dynamic> backedUpApps = jsonDecode(rawResult);

        logNotifier.add(
          'Native extraction finished. Received ${backedUpApps.length} archives.',
          level: 'INFO',
        );

        for (int i = 0; i < backedUpApps.length; i++) {
          if (isCancelled) {
            logNotifier.add('App Backup cancelled by user.', level: 'INFO');
            progressController.add(
              ProgressUpdate(
                currentItem: 'CANCELLED',
                currentProgress: (i) / backedUpApps.length,
                overallProgress: (i) / backedUpApps.length,
                isDone: true,
                error: 'Operation Cancelled',
              ),
            );
            return;
          }

          final appData = backedUpApps[i];
          final String pkg = appData['package'];
          final String appName = appData['name'];
          final String version = appData['version'];
          final String fileName = appData['fileName'];
          final String filePath = '${AppConstants.appBackupPath}/$fileName';

          logNotifier.add(
            'Registering archive: $appName v$version ($pkg)',
            level: 'DEBUG',
          );

          await BackupService.registerFileBackup(
            category: 'Apps',
            filePath: filePath,
            fileName: fileName,
            recordCount: 1,
            label: '$appName (v$version)',
          );

          await container
              .read(activityProvider.notifier)
              .log(
                'App Backup',
                'Backed up $appName package',
                sessionId: sessionId,
              );

          progressController.add(
            ProgressUpdate(
              currentItem: 'BACKING UP $appName...',
              currentProgress: (i + 1) / backedUpApps.length,
              overallProgress: (i + 1) / backedUpApps.length,
            ),
          );
        }

        progressController.add(
          ProgressUpdate(
            currentItem: 'BACKUP COMPLETE',
            currentProgress: 1.0,
            overallProgress: 1.0,
            isDone: true,
          ),
        );

        await NativeBridge.showNotification(
          'App Backup',
          '${packages.length} apps backed up successfully.',
        );
      } catch (e) {
        logNotifier.add(
          'CRITICAL ERROR DURING APP BACKUP: ${e.toString()}',
          level: 'ERROR',
        );
        progressController.add(
          ProgressUpdate(
            currentItem: 'BACKUP FAILED',
            currentProgress: 0.0,
            overallProgress: 0.0,
            isDone: true,
            error: UIUtils.formatError(e),
          ),
        );
      }
    });
  }

  void _showBackupOptionsDialog() {
    final selectedApps = _apps
        .where((app) => _selectedPackages.contains(app.packageName))
        .toList();
    final Map<String, bool> dataSettings = {
      for (var pkg in _selectedPackages) pkg: false,
    };

    showGlassDialog(
      context: context,
      title: 'Backup Options',
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return SizedBox(
            width: double.maxFinite,
            height: 400,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select apps to include internal data backup. Root access is required for data extraction.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: selectedApps.length,
                    itemBuilder: (context, index) {
                      final app = selectedApps[index];
                      final pkg = app.packageName;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          borderRadius: BorderRadius.circular(15),
                          child: Row(
                            children: [
                              app.icon != null
                                  ? Image.memory(
                                      app.icon!,
                                      width: 24,
                                      height: 24,
                                    )
                                  : const Icon(Icons.android, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  app.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Spacer(),
                              if (_isRooted)
                                GlassSwitch(
                                  value: dataSettings[pkg] ?? false,
                                  onChanged: (v) {
                                    setDialogState(() => dataSettings[pkg] = v);
                                  },
                                  activeColor: AppTheme.magentaNeon,
                                )
                              else
                                const Icon(
                                  Icons.lock_outline,
                                  size: 16,
                                  color: Colors.white24,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _runBackup(dataSettings);
          },
          child: const Text(
            'START BACKUP',
            style: TextStyle(
              color: AppTheme.cyanNeon,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _isRooted = ref.watch(rootStatusProvider);
    final filteredApps = _apps.where((app) {
      final name = app.name.toLowerCase();
      final pkg = app.packageName.toLowerCase();
      return name.contains(_filter.toLowerCase()) ||
          pkg.contains(_filter.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Backup'),
        actions: [
          IconButton(
            onPressed: () {
              final filteredPkgs = _apps
                  .where((app) {
                    final name = app.name.toLowerCase();
                    final pkg = app.packageName.toLowerCase();
                    return name.contains(_filter.toLowerCase()) ||
                        pkg.contains(_filter.toLowerCase());
                  })
                  .map((a) => a.packageName)
                  .toSet();

              setState(() {
                if (_selectedPackages.containsAll(filteredPkgs)) {
                  _selectedPackages.removeAll(filteredPkgs);
                } else {
                  _selectedPackages.addAll(filteredPkgs);
                }
              });
            },
            icon: Icon(
              _selectedPackages.length == _apps.length && _apps.isNotEmpty
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
            ),
            tooltip: 'Select/Deselect All',
          ),
          Row(
            spacing: 4,
            children: [
              const Text(
                'SYSTEM',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                maxLines: 2,
              ),
              GlassSwitch(
                value: _showSystemApps,
                onChanged: (v) {
                  setState(() {
                    _showSystemApps = v;
                    _selectedPackages.clear();
                  });
                  _fetchApps();
                },
                activeColor: AppTheme.cyanNeon,
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              onChanged: (v) => setState(() => _filter = v),
              decoration: InputDecoration(
                hintText: 'Search packages...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.cyanNeon),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: filteredApps.length,
              itemBuilder: (context, index) {
                final app = filteredApps[index];
                final pkg = app.packageName;
                final isSelected = _selectedPackages.contains(pkg);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: GlassListTile(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedPackages.remove(pkg);
                        } else {
                          _selectedPackages.add(pkg);
                        }
                      });
                    },
                    padding: EdgeInsets.symmetric(
                      horizontal: 10,
                    ).copyWith(right: 0),
                    leading: app.icon != null
                        ? Image.memory(app.icon!, width: 40, height: 40)
                        : const Icon(Icons.android, color: AppTheme.cyanNeon),
                    title: Text(
                      '${app.name} (${app.versionName})',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      pkg,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    trailing: Checkbox(
                      value: isSelected,
                      activeColor: AppTheme.cyanNeon,
                      onChanged: (v) {
                        setState(() {
                          if (v!) {
                            _selectedPackages.add(pkg);
                          } else {
                            _selectedPackages.remove(pkg);
                          }
                        });
                      },
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        child: NeonButton(
          label: 'BACKUP ${_selectedPackages.length} SELECTED',
          onPressed: _selectedPackages.isEmpty
              ? () {}
              : _showBackupOptionsDialog,
          color: AppTheme.cyanNeon,
          icon: Icons.backup,
        ),
      ),
    );
  }
}

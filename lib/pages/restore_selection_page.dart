import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:setupsync/pages/settings_page.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/restore_tile.dart';
import 'progress_page.dart';
import '../services/native_bridge.dart';
import '../services/activity_service.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/log_service.dart';
import '../services/backup_service.dart';
import '../models/backup_record.dart';
import '../services/settings_service.dart';
import '../services/encryption_service.dart';
import 'package:line_icons/line_icons.dart';
import 'whatsapp_migration_page.dart';
import '../services/root_service.dart';
import '../widgets/neon_button.dart';

class RestoreSelectionPage extends ConsumerStatefulWidget {
  const RestoreSelectionPage({super.key});

  @override
  ConsumerState<RestoreSelectionPage> createState() =>
      _RestoreSelectionPageState();
}

class _RestoreSelectionPageState extends ConsumerState<RestoreSelectionPage> {
  List<BackupRecord> _backups = [];
  bool _loading = true;
  String? _selectedCategory;
  bool _isRooted = false;
  Set<String> _selectedAppRecordIds = {};

  @override
  void initState() {
    super.initState();
    _fetchBackups();
  }

  Future<void> _fetchBackups() async {
    try {
      final records = BackupService.getBackups();
      if (mounted) {
        setState(() {
          _backups = records;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, List<BackupRecord>> get _groupedBackups {
    final Map<String, List<BackupRecord>> grouped = {};
    for (var b in _backups) {
      grouped.putIfAbsent(b.category, () => []).add(b);
    }
    return grouped;
  }

  void _runManualPicker(BuildContext context) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );

    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;

      if (!path.endsWith('.apk')) {
        String? key = SettingsService.getEncryptionKey();
        try {
          final encrypted = await File(path).readAsString();
          EncryptionService.decryptString(encrypted, key);
        } catch (_) {
          key = await _requestEncryptionKey(context, isRetry: true);
          if (key == null) return;
          try {
            final encrypted = await File(path).readAsString();
            EncryptionService.decryptString(encrypted, key);
          } catch (_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Decryption failed. Incorrect key.'),
              ),
            );
            return;
          }
        }
      }

      _performRestore(context, 'Manual Restore', 'External', path, (p) async {
        if (p.endsWith('.apk')) {
          await NativeBridge.restoreApp(p);
        } else {
          try {
            final key = SettingsService.getEncryptionKey();
            final encrypted = await File(p).readAsString();
            EncryptionService.decryptString(encrypted, key);
          } catch (_) {}
        }
      });
    }
  }

  void _confirmDeleteCategory(BuildContext context, String category) {
    showGlassDialog(
      context: context,
      title: 'Delete Category Backups',
      content: Text(
        'Are you sure you want to delete ALL $category backups? This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () {
            BackupService.deleteCategory(category);
            Navigator.pop(context);
            _fetchBackups();
            setState(() => _selectedCategory = null);
          },
          child: const Text(
            'DELETE ALL',
            style: TextStyle(color: AppTheme.alertRed),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteBackup(BuildContext context, BackupRecord record) {
    showGlassDialog(
      context: context,
      title: 'Delete Backup',
      content: const Text('Are you sure you want to delete this backup?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () {
            BackupService.deleteBackupById(record.id);
            Navigator.pop(context);
            _fetchBackups();
          },
          child: const Text(
            'DELETE',
            style: TextStyle(color: AppTheme.alertRed),
          ),
        ),
      ],
    );
  }

  Future<String?> _requestEncryptionKey(
    BuildContext context, {
    bool isRetry = false,
  }) async {
    final defaultKey = SettingsService.getEncryptionKey();
    final controller = TextEditingController(text: isRetry ? '' : defaultKey);
    bool obscure = true;

    return await showGlassDialog<String>(
      context: context,
      title: 'Decryption Key',
      content: StatefulBuilder(
        builder: (context, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isRetry
                    ? 'The saved encryption key is incorrect or has been changed. Please enter the correct password.'
                    : 'Enter the key used during backup. If left blank, the default key is applied.',
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                obscureText: obscure,
                decoration: InputDecoration(
                  hintText: 'Encryption key...',
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility : Icons.visibility_off,
                      color: Colors.white54,
                    ),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text(
            'DECRYPT',
            style: TextStyle(color: AppTheme.cyanNeon),
          ),
        ),
      ],
    );
  }

  void _performRestore(
    BuildContext context,
    String title,
    String category,
    String path,
    Future<void> Function(String path) restoreAction,
  ) {
    final sessionId = 'restore_${DateTime.now().millisecondsSinceEpoch}';
    final progressController = StreamController<ProgressUpdate>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressPage(
          title: title,
          progressStream: progressController.stream,
          sessionId: sessionId,
        ),
      ),
    );

    Future.microtask(() async {
      final container = ProviderScope.containerOf(context, listen: false);
      final logNotifier = container.read(
        sessionLogsProvider(sessionId).notifier,
      );

      try {
        LogService.startSession(sessionId);
        logNotifier.add('Starting restore for $category', level: 'INFO');

        progressController.add(
          ProgressUpdate(
            currentItem: 'ANALYZING $category ARCHIVE...',
            currentProgress: 0.3,
            overallProgress: 0.2,
          ),
        );

        if (category == 'SMS') {
          progressController.add(
            ProgressUpdate(
              currentItem: 'MESSAGE RESTORE STARTED',
              currentProgress: 1.0,
              overallProgress: 1.0,
            ),
          );
          logNotifier.add(
            'SMS Restore: Background processing active',
            level: 'INFO',
          );
        }

        await restoreAction(path);

        final fileName = path.split('/').last;
        logNotifier.add('Restore completed for $fileName', level: 'INFO');

        await container
            .read(activityProvider.notifier)
            .log(
              'Data Recovery',
              'Restored $category from $fileName',
              sessionId: sessionId,
            );

        progressController.add(
          ProgressUpdate(
            currentItem: 'RESTORE SUCCESSFUL',
            currentProgress: 1.0,
            overallProgress: 1.0,
            isDone: true,
          ),
        );

        await NativeBridge.showNotification(
          'Restore Complete',
          '$category restore finished.',
        );
      } catch (e) {
        logNotifier.add('RESTORE ERROR: ${e.toString()}', level: 'ERROR');
        progressController.add(
          ProgressUpdate(
            currentItem: 'RESTORE FAILED',
            currentProgress: 0.0,
            overallProgress: 0.0,
            isDone: true,
            error: e.toString(),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _isRooted = ref.watch(rootStatusProvider);
    final grouped = _groupedBackups;
    final categories = grouped.keys.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedCategory == null
              ? 'Data Recovery'
              : '$_selectedCategory Restore',
        ),
        leading: _selectedCategory != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedCategory = null),
              )
            : null,
        actions: [
          if (_selectedCategory == 'Apps' &&
              grouped['Apps'] != null &&
              grouped['Apps']!.isNotEmpty)
            IconButton(
              icon: Icon(
                _selectedAppRecordIds.length == grouped['Apps']!.length
                    ? Icons.deselect
                    : Icons.select_all,
              ),
              onPressed: () {
                setState(() {
                  if (_selectedAppRecordIds.length == grouped['Apps']!.length) {
                    _selectedAppRecordIds.clear();
                  } else {
                    _selectedAppRecordIds = grouped['Apps']!
                        .map((r) => r.id)
                        .toSet();
                  }
                });
              },
              tooltip: 'Select/Deselect All',
            ),
          if (_selectedCategory != null &&
              grouped[_selectedCategory] != null &&
              grouped[_selectedCategory]!.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () =>
                  _confirmDeleteCategory(context, _selectedCategory!),
              tooltip: 'Clear Category',
            ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.cyanNeon),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectedCategory == null) ...[
                    const GlassCard(
                      opacity: 0.1,
                      child: Text(
                        'Select a data category to browse available backups for recovery.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'BACKUP CATEGORIES',
                      style: TextStyle(
                        letterSpacing: 2,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _backups.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(40),
                              child: Text(
                                'No backup records found',
                                style: TextStyle(color: Colors.white38),
                              ),
                            ),
                          )
                        : Column(
                            children: categories.map((cat) {
                              final count = grouped[cat]!.length;
                              IconData icon = Icons.storage;
                              Color color = AppTheme.cyanNeon;
                              if (cat == 'Apps') {
                                icon = Icons.apps;
                                color = AppTheme.magentaNeon;
                              } else if (cat == 'SMS') {
                                icon = Icons.message;
                              } else if (cat == 'Calls') {
                                icon = Icons.call;
                                color = Colors.orangeAccent;
                              } else if (cat == 'Contacts') {
                                icon = Icons.contacts;
                                color = Colors.greenAccent;
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: RestoreTile(
                                  title: cat == 'Apps'
                                      ? 'App Backups'
                                      : '$cat Backups',
                                  desc: '$count backups available',
                                  icon: icon,
                                  color: color,
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                ),
                              );
                            }).toList(),
                          ),
                    const SizedBox(height: 30),
                    const Text(
                      'SPECIAL UTILITIES',
                      style: TextStyle(
                        letterSpacing: 2,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    RestoreTile(
                      title: 'WhatsApp Migration',
                      desc: 'Restore media & database from local zip archive',
                      icon: LineIcons.whatSApp,
                      color: const Color(0xFF25D366),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const WhatsAppMigrationPage(isRestore: true),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'MANUAL OVERRIDE',
                      style: TextStyle(
                        letterSpacing: 2,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    RestoreTile(
                      title: 'Pick File Manually',
                      desc: 'Select a specific backup file from storage',
                      icon: Icons.folder_open,
                      color: Colors.white38,
                      onTap: () => _runManualPicker(context),
                    ),
                  ] else ...[
                    Column(
                      children: grouped[_selectedCategory]!.map((record) {
                        final String dateStr = DateFormat(
                          'MMM dd, yyyy • HH:mm',
                        ).format(DateTime.parse(record.timestamp));

                        final String recordInfo = record.category == 'Apps'
                            ? 'APPLICATION PACKAGE'
                            : '${record.recordCount} records detected';

                        final String displayLabel = record.label != null
                            ? record.label!.toUpperCase()
                            : '${record.category} Backup';

                        final bool isSelected = _selectedAppRecordIds.contains(
                          record.id,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: RestoreTile(
                            title: displayLabel,
                            desc: '$recordInfo\n$dateStr',
                            icon: record.category == 'Apps'
                                ? Icons.apps
                                : Icons.storage,
                            color: record.category == 'Apps'
                                ? AppTheme.magentaNeon
                                : (record.category == 'SMS'
                                      ? AppTheme.cyanNeon
                                      : Colors.orangeAccent),
                            isLocked: record.category != 'Apps',
                            trailing: record.category == 'Apps'
                                ? Checkbox(
                                    value: isSelected,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v!) {
                                          _selectedAppRecordIds.add(record.id);
                                        } else {
                                          _selectedAppRecordIds.remove(
                                            record.id,
                                          );
                                        }
                                      });
                                    },
                                    activeColor: AppTheme.magentaNeon,
                                  )
                                : null,
                            onDelete: () =>
                                _confirmDeleteBackup(context, record),
                            onTap: () async {
                              if (record.category == 'Apps') {
                                setState(() {
                                  if (isSelected) {
                                    _selectedAppRecordIds.remove(record.id);
                                  } else {
                                    _selectedAppRecordIds.add(record.id);
                                  }
                                });
                                return;
                              }

                              if (record.category == 'SMS') {
                                final isDefault =
                                    await NativeBridge.isDefaultSmsApp();
                                if (!isDefault) {
                                  final setNow = await showGlassDialog<bool>(
                                    context: context,
                                    title: 'Default SMS Required',
                                    content: const Text(
                                      'To restore messages, SetupSync must temporarily be set as the default SMS application.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('CANCEL'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text(
                                          'PROCEED',
                                          style: TextStyle(
                                            color: AppTheme.cyanNeon,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                  if (setNow == true) {
                                    final success =
                                        await NativeBridge.setDefaultSmsApp();
                                    if (!success) return;
                                  } else {
                                    return;
                                  }
                                }
                              }

                              String? key = SettingsService.getEncryptionKey();
                              String? jsonStr;
                              final encryptedContent = await File(
                                record.filePath,
                              ).readAsString();

                              try {
                                jsonStr = EncryptionService.decryptString(
                                  encryptedContent,
                                  key,
                                );
                              } catch (_) {
                                key = await _requestEncryptionKey(
                                  context,
                                  isRetry: true,
                                );
                                if (key == null) return;
                                try {
                                  jsonStr = EncryptionService.decryptString(
                                    encryptedContent,
                                    key,
                                  );
                                } catch (_) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Decryption failed. Incorrect key.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                              }

                              if (!mounted) return;

                              _performRestore(
                                context,
                                'Data Recovery',
                                record.category,
                                record.filePath,
                                (path) async {
                                  if (record.category == 'SMS') {
                                    await NativeBridge.restoreSMS(jsonStr!);
                                  } else if (record.category == 'Calls') {
                                    await NativeBridge.restoreCallLogs(
                                      jsonStr!,
                                    );
                                  } else if (record.category == 'Contacts') {
                                    await NativeBridge.restoreContacts(
                                      jsonStr!,
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
      bottomNavigationBar:
          _selectedCategory == 'Apps' && _selectedAppRecordIds.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(20),
              child: NeonButton(
                label: 'RESTORE ${_selectedAppRecordIds.length} APPS',
                onPressed: _showRestoreOptionsDialog,
                color: AppTheme.magentaNeon,
                icon: Icons.restore,
              ),
            )
          : null,
    );
  }

  void _showRestoreOptionsDialog() {
    final recordsToRestore = _backups
        .where((r) => _selectedAppRecordIds.contains(r.id))
        .toList();
    final Map<String, bool> dataSettings = {
      for (var id in _selectedAppRecordIds) id: false,
    };

    showGlassDialog(
      context: context,
      title: 'Restore Options',
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return SizedBox(
            width: double.maxFinite,
            height: 400,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select which apps should restore their internal data. Note that restoration requires root and will overwrite current app state.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: recordsToRestore.length,
                    itemBuilder: (context, index) {
                      final record = recordsToRestore[index];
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
                              const Icon(
                                Icons.apps,
                                size: 24,
                                color: AppTheme.magentaNeon,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  record.label ?? record.id,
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
                                  value: dataSettings[record.id] ?? false,
                                  onChanged: (v) {
                                    setDialogState(
                                      () => dataSettings[record.id] = v,
                                    );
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
            _runBatchRestore(recordsToRestore, dataSettings);
          },
          child: const Text(
            'START RESTORE',
            style: TextStyle(
              color: AppTheme.magentaNeon,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _runBatchRestore(
    List<BackupRecord> recordsToRestore,
    Map<String, bool> dataSettings,
  ) {
    final sessionId =
        'app_batch_restore_${DateTime.now().millisecondsSinceEpoch}';
    final progressController = StreamController<ProgressUpdate>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressPage(
          title: 'App Restore',
          progressStream: progressController.stream,
          sessionId: sessionId,
        ),
      ),
    );

    Future.microtask(() async {
      final container = ProviderScope.containerOf(context, listen: false);
      final logNotifier = container.read(
        sessionLogsProvider(sessionId).notifier,
      );

      try {
        LogService.startSession(sessionId);
        logNotifier.add(
          'Starting batch restore for ${recordsToRestore.length} apps',
          level: 'INFO',
        );

        for (int i = 0; i < recordsToRestore.length; i++) {
          final record = recordsToRestore[i];
          final includeData = dataSettings[record.id] ?? false;

          progressController.add(
            ProgressUpdate(
              currentItem: 'RESTORING ${record.label ?? record.id}...',
              currentProgress: (i + 1) / recordsToRestore.length,
              overallProgress: (i + 1) / recordsToRestore.length,
            ),
          );

          await NativeBridge.restoreApp(
            record.filePath,
            includeData: includeData,
          );

          await container
              .read(activityProvider.notifier)
              .log(
                'Data Recovery',
                'Restored App ${record.label ?? record.id} (Data: $includeData)',
                sessionId: sessionId,
              );
        }

        progressController.add(
          ProgressUpdate(
            currentItem: 'RESTORE COMPLETE',
            currentProgress: 1.0,
            overallProgress: 1.0,
            isDone: true,
          ),
        );

        await NativeBridge.showNotification(
          'Restore Complete',
          '${recordsToRestore.length} apps restored successfully.',
        );
      } catch (e) {
        logNotifier.add('BATCH RESTORE ERROR: ${e.toString()}', level: 'ERROR');
        progressController.add(
          ProgressUpdate(
            currentItem: 'RESTORE FAILED',
            currentProgress: 0.0,
            overallProgress: 0.0,
            isDone: true,
            error: e.toString(),
          ),
        );
      }
    });
  }
}

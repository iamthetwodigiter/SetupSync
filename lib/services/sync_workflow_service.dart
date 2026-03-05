import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/native_bridge.dart';
import '../services/backup_service.dart';
import '../services/activity_service.dart';
import '../services/log_service.dart';
import '../pages/progress_page.dart';
import '../services/task_manager.dart';
import '../models/task_model.dart';
import 'package:permission_handler/permission_handler.dart';

class SyncWorkflowService {
  final Ref _ref;

  SyncWorkflowService(this._ref);

  Future<void> runQuickSync(BuildContext context) async {
    await _runMultiBackup(
      context,
      title: 'Quick Sync',
      categories: ['SMS', 'Calls', 'Contacts'],
    );
  }

  Future<void> runComprehensiveBackup(BuildContext context) async {
    await _runMultiBackup(
      context,
      title: 'Comprehensive Backup',
      categories: ['SMS', 'Calls', 'Contacts', 'Apps'],
    );
  }

  Future<void> _runMultiBackup(
    BuildContext context, {
    required String title,
    required List<String> categories,
  }) async {
    final sessionId = 'backup_${DateTime.now().millisecondsSinceEpoch}';
    final progressController = StreamController<ProgressUpdate>();

    bool isCancelled = false;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressPage(
          title: title,
          progressStream: progressController.stream,
          sessionId: sessionId,
          onCancel: () {
            isCancelled = true;
          },
        ),
      ),
    );

    Future.microtask(() async {
      final logNotifier = _ref.read(sessionLogsProvider(sessionId).notifier);
      final taskManager = _ref.read(taskManagerProvider);

      taskManager.addTask(SyncTask(
        id: sessionId,
        name: title,
        category: 'Backup',
        status: TaskStatus.running,
        progress: 0.0,
      ));

      try {
        if (categories.contains('SMS')) await Permission.sms.request();
        if (categories.contains('Calls') || categories.contains('Contacts')) {
           if (categories.contains('Calls')) await Permission.phone.request();
           if (categories.contains('Contacts')) await Permission.contacts.request();
        }

        LogService.startSession(sessionId);
        logNotifier.add('Starting $title session...', level: 'INFO');

        for (int i = 0; i < categories.length; i++) {
          if (isCancelled) {
            logNotifier.add('Sync cancelled by user.', level: 'INFO');
            progressController.add(ProgressUpdate(
              currentItem: 'CANCELLED',
              currentProgress: 0.0,
              overallProgress: i / categories.length,
              isDone: true,
              error: 'Operation Cancelled',
            ));
            taskManager.updateTask(sessionId, status: TaskStatus.failed, error: 'Cancelled by user');
            return;
          }

          final cat = categories[i];
          final overallProgress = i / categories.length;

          progressController.add(ProgressUpdate(
            currentItem: 'PROCESSING ${cat.toUpperCase()}...',
            currentProgress: 0.0,
            overallProgress: overallProgress,
          ));

          taskManager.updateTask(sessionId, progress: overallProgress);

          logNotifier.add('Fetching $cat from system...', level: 'DEBUG');

          if (cat == 'Apps') {
            final allAppsRaw = await NativeBridge.getAllApps();
            final List<dynamic> allApps = jsonDecode(allAppsRaw);
            final List<Map<String, dynamic>> configs = allApps
                .where((app) => !(app['isSystem'] as bool))
                .map((app) => {
                      'package': app['package'],
                      'includeData': false,
                    })
                .toList();

            final rawApps = await NativeBridge.backupApps(configs);
            final List<dynamic> backedUpApps = jsonDecode(rawApps);

            logNotifier.add('Extracted ${backedUpApps.length} application packages', level: 'INFO');

            for (int j = 0; j < backedUpApps.length; j++) {
              if (isCancelled) {
                 logNotifier.add('App Backup cancelled by user during indexing.', level: 'INFO');
                 return;
              }

              final appData = backedUpApps[j];
              final String pkg = appData['package'];
              final String appName = appData['name'];
              final String filePath = '/storage/emulated/0/SetupSync/Backups/Apps/$pkg.apk';

              await BackupService.registerFileBackup(
                category: 'Apps',
                filePath: filePath,
                fileName: '$pkg.apk',
                recordCount: 1,
                label: appName,
              );
              
              progressController.add(ProgressUpdate(
                currentItem: 'INDEXING $appName...',
                currentProgress: (j + 1) / backedUpApps.length,
                overallProgress: overallProgress + ((j + 1) / backedUpApps.length * (1.0 / categories.length)),
              ));
            }
          } else {
            String rawData = '[]';
            int count = 0;

            if (cat == 'SMS') {
              rawData = await NativeBridge.backupSMS();
            } else if (cat == 'Calls') {
              rawData = await NativeBridge.backupCallLogs();
            } else if (cat == 'Contacts') {
              rawData = await NativeBridge.backupContacts();
            }
            
            count = (jsonDecode(rawData) as List).length;

            progressController.add(ProgressUpdate(
              currentItem: 'SAVING $cat DATA...',
              currentProgress: 0.5,
              overallProgress: overallProgress + (0.5 / categories.length),
            ));

            final record = await BackupService.saveBackup(
              category: cat,
              content: rawData,
              recordCount: count,
            );

            if (record != null) {
              logNotifier.add('Saved $count $cat records to ${record.filePath}', level: 'INFO');
            }
          }
        }

        await _ref.read(activityProvider.notifier).log(
              'System Sync',
              'Completed $title for ${categories.join(", ")}',
              sessionId: sessionId,
            );

        progressController.add(ProgressUpdate(
          currentItem: 'SYNCHRONIZATION COMPLETE',
          currentProgress: 1.0,
          overallProgress: 1.0,
          isDone: true,
        ));

        taskManager.updateTask(sessionId, status: TaskStatus.completed, progress: 1.0);
        await NativeBridge.showNotification('Sync Complete', '$title finished successfully.');
      } catch (e) {
        logNotifier.add('CRITICAL ERROR: ${e.toString()}', level: 'ERROR');
        progressController.add(ProgressUpdate(
          currentItem: 'FAILED',
          currentProgress: 0.0,
          overallProgress: 0.0,
          isDone: true,
          error: e.toString(),
        ));
        taskManager.updateTask(sessionId, status: TaskStatus.failed, error: e.toString());
      }
    });
  }
}

final syncWorkflowServiceProvider = Provider((ref) => SyncWorkflowService(ref));

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import 'package:easy_stepper/easy_stepper.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/sync_progress_bar.dart';
import '../services/settings_service.dart';
import '../services/log_service.dart';
import '../utils/ui_utils.dart';

class ProgressPage extends ConsumerStatefulWidget {
  final String title;
  final Stream<ProgressUpdate> progressStream;
  final String sessionId;
  final VoidCallback? onCancel;

  const ProgressPage({
    super.key,
    required this.title,
    required this.progressStream,
    required this.sessionId,
    this.onCancel,
  });

  @override
  ConsumerState<ProgressPage> createState() => _ProgressPageState();
}

class ProgressUpdate {
  final String currentItem;
  final String? itemIcon;
  final double currentProgress;
  final double overallProgress;
  final bool isDone;
  final String? error;

  ProgressUpdate({
    required this.currentItem,
    this.itemIcon,
    required this.currentProgress,
    required this.overallProgress,
    this.isDone = false,
    this.error,
  });
}

class _ProgressPageState extends ConsumerState<ProgressPage> {
  ProgressUpdate? _latestUpdate;
  final ScrollController _logScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    LogService.startSession(widget.sessionId);
    widget.progressStream.listen((update) {
      if (mounted) {
        setState(() {
          _latestUpdate = update;
        });

        ref
            .read(sessionLogsProvider(widget.sessionId).notifier)
            .add(update.currentItem);
        if (update.error != null) {
          ref
              .read(sessionLogsProvider(widget.sessionId).notifier)
              .add('ERROR: ${update.error}', level: 'ERROR');
        }

        if (update.isDone) {
          ref
              .read(sessionLogsProvider(widget.sessionId).notifier)
              .add('PROCESS COMPLETED');
          LogService.stopSession();
        }

        if (_logScrollController.hasClients) {
          _logScrollController.animateTo(
            _logScrollController.position.maxScrollExtent + 100,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    LogService.stopSession();
    _logScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDebug = ref.watch(debugModeProvider);
    final sessionLogs = ref.watch(sessionLogsProvider(widget.sessionId));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title),
        automaticallyImplyLeading: _latestUpdate?.isDone ?? false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            EasyStepper(
              activeStep: _latestUpdate?.isDone == true
                  ? 2
                  : (_latestUpdate == null ? 0 : 1),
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
              steps: [
                EasyStep(
                  icon: Icon(
                    Icons.power_settings_new,
                    size: 14,
                  ),
                  title: 'Init',
                ),
                EasyStep(
                  icon: Icon(
                    Icons.sync,
                    size: 14,
                  ),
                  title: 'Sync',
                ),
                EasyStep(
                  icon: Icon(
                    Icons.check,
                    size: 14,
                  ),
                  title: 'Done',
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_latestUpdate != null) ...[
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.sync, size: 40, color: AppTheme.cyanNeon),
                    const SizedBox(height: 16),
                    Text(
                      _latestUpdate!.currentItem,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _latestUpdate!.isDone ? 'COMPLETED' : 'PROCESSING...',
                      style: TextStyle(
                        color: _latestUpdate!.isDone
                            ? AppTheme.successGreen
                            : AppTheme.cyanNeon,
                        letterSpacing: 2,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SyncProgressBar(
                label: 'ITEM PROGRESS',
                value: _latestUpdate!.currentProgress,
                color: AppTheme.magentaNeon,
              ),
              const SizedBox(height: 16),
              SyncProgressBar(
                label: 'TOTAL PROGRESS',
                value: _latestUpdate!.overallProgress,
                color: AppTheme.cyanNeon,
              ),

              const SizedBox(height: 24),

              if (isDebug) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'SESSION TRACE',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      color: Colors.white38,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    opacity: 0.05,
                    borderRadius: BorderRadius.circular(12),
                    child: ListView.builder(
                      controller: _logScrollController,
                      itemCount: sessionLogs.length,
                      itemBuilder: (context, index) {
                        final log = sessionLogs[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '[${log.level}] ${log.message}',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              color: log.level == 'ERROR'
                                  ? AppTheme.alertRed
                                  : Colors.white70,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],

              if (_latestUpdate!.isDone) ...[
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cyanNeon,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'FINISH',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ] else if (widget.onCancel != null) ...[
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.alertRed.withValues(alpha: 0.1),
                    foregroundColor: AppTheme.alertRed,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: AppTheme.alertRed),
                    ),
                  ),
                  onPressed: () {
                    widget.onCancel!();
                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text(
                    'CANCEL OPERATION',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],

              if (_latestUpdate!.error != null) ...[
                const SizedBox(height: 20),
                Text(
                  'ERROR: ${UIUtils.formatError(_latestUpdate!.error)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.alertRed,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ] else
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.cyanNeon),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

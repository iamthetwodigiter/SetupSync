import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:setupsync/pages/settings_page.dart';
import '../services/activity_service.dart';
import '../services/log_service.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';

class ActivityLogPage extends ConsumerWidget {
  const ActivityLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activityProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync History'),
        actions: [
          if (activities.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClear(context, ref),
              tooltip: 'Clear All',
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
      body: activities.isEmpty
          ? const Center(
              child: Text(
                'No activity recorded',
                style: TextStyle(
                  color: Colors.white24,
                  letterSpacing: 1,
                  fontSize: 12,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: activities.length,
              itemBuilder: (context, index) {
                final log = activities[index];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      collapsedShape: const RoundedRectangleBorder(
                        side: BorderSide.none,
                      ),
                      shape: const RoundedRectangleBorder(
                        side: BorderSide.none,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            (log.success
                                    ? AppTheme.cyanNeon
                                    : AppTheme.alertRed)
                                .withValues(alpha: 0.1),
                        child: Icon(
                          log.success ? Icons.sync : Icons.error_outline,
                          color: log.success
                              ? AppTheme.cyanNeon
                              : AppTheme.alertRed,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        log.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        DateFormat(
                          'MMM dd • HH:mm:ss',
                        ).format(DateTime.parse(log.timestamp)),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white38,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Colors.white24,
                            ),
                            onPressed: () => ref
                                .read(activityProvider.notifier)
                                .delete(index),
                          ),
                          if (log.sessionId != null)
                            const Icon(
                              Icons.expand_more,
                              size: 18,
                              color: Colors.white24,
                            ),
                        ],
                      ),
                      children: [
                        if (log.sessionId != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  log.description,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'SESSION TRACE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.cyanNeon,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GlassCard(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  opacity: 0.05,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Consumer(
                                    builder: (context, ref, _) {
                                      final sessionLogs = ref.watch(
                                        sessionLogsProvider(log.sessionId!),
                                      );
                                      if (sessionLogs.isEmpty) {
                                        return const Text(
                                          'No trace data available',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.white24,
                                          ),
                                        );
                                      }
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: sessionLogs.map((s) {
                                          final time = DateFormat(
                                            'HH:mm:ss',
                                          ).format(DateTime.parse(s.timestamp));
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 4.0,
                                            ),
                                            child: Text(
                                              '[$time] [${s.level}] ${s.message}',
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 10,
                                                color: s.level == 'ERROR'
                                                    ? AppTheme.alertRed
                                                    : (s.level == 'DEBUG'
                                                          ? Colors.white38
                                                          : Colors.white70),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  void _confirmClear(BuildContext context, WidgetRef ref) {
    showGlassDialog(
      context: context,
      title: 'Clear History',
      content: const Text(
        'All activity records will be permanently removed from storage.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        TextButton(
          onPressed: () {
            ref.read(activityProvider.notifier).clear();
            Navigator.pop(context);
          },
          child: const Text(
            'CLEAR ALL',
            style: TextStyle(color: AppTheme.alertRed),
          ),
        ),
      ],
    );
  }
}

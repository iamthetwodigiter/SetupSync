import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../widgets/device_info_card.dart';
import '../widgets/glass_widgets.dart';
import '../core/theme.dart';
import '../core/constants.dart';
import 'settings_page.dart';
import 'permissions_page.dart';
import 'software_hub_page.dart';
import 'persona_selection_page.dart';
import '../services/persona_service.dart';
import 'activity_log_page.dart';
import '../services/activity_service.dart';
import '../widgets/action_card.dart';
import '../services/sync_workflow_service.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import '../services/settings_service.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final GlobalKey _personaKey = GlobalKey();
  final GlobalKey _deviceKey = GlobalKey();
  final GlobalKey _syncKey = GlobalKey();
  final GlobalKey _hubKey = GlobalKey();

  late TutorialCoachMark tutorialCoachMark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Permission.storage.request();
      await Permission.manageExternalStorage.request();
      
      if (!SettingsService.hasSeenTutorial()) {
        _showTutorial();
      }
    });
  }

  void _showTutorial() {
    tutorialCoachMark = TutorialCoachMark(
      targets: _createTargets(),
      colorShadow: Colors.black,
      opacityShadow: 0.85,
      paddingFocus: 10,
      onFinish: () => SettingsService.setHasSeenTutorial(true),
      onClickTarget: (target) {},
      onSkip: () {
        SettingsService.setHasSeenTutorial(true);
        return true;
      },
    )..show(context: context);
  }

  List<TargetFocus> _createTargets() {
    List<TargetFocus> targets = [];
    targets.add(
      TargetFocus(
        identify: "persona",
        keyTarget: _personaKey,
        alignSkip: Alignment.topRight,
        contents: [
          TargetContent(
            align: ContentAlign.bottom,
            builder: (context, controller) {
              return GlassCard(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Switch Personas",
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.cyanNeon, fontSize: 20),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Tap here to switch between Basic, Power, and Super User modes to unlock advanced system features.",
                      style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
    targets.add(
      TargetFocus(
        identify: "device",
        keyTarget: _deviceKey,
        contents: [
          TargetContent(
            align: ContentAlign.bottom,
            builder: (context, controller) {
              return GlassCard(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "System Health",
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.cyanNeon, fontSize: 20),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Monitor your storage, RAM, and Root status in real-time.",
                      style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
    targets.add(
      TargetFocus(
        identify: "sync",
        keyTarget: _syncKey,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            builder: (context, controller) {
              return GlassCard(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "One-Tap Backup",
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.cyanNeon, fontSize: 20),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Quickly aggregate SMS, Contacts, and Call Logs into a secure local archive.",
                      style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
    targets.add(
      TargetFocus(
        identify: "hub",
        keyTarget: _hubKey,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            builder: (context, controller) {
              return GlassCard(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Software Hub",
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.cyanNeon, fontSize: 20),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "The nerve center for downloading and managing tools directly from high-speed release channels.",
                      style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
    return targets;
  }

  void _showQuickSyncInfo() {
    showGlassDialog(
      context: context,
      title: 'Quick Sync',
      content: const Text(
        'Quick Sync allows you to perform a rapid synchronization of your core system data (SMS, Call Logs, Contacts) to the local archive in one tap.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            ref.read(syncWorkflowServiceProvider).runQuickSync(context);
          },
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
    final persona = ref.watch(personaProvider);
    final personaNotifier = ref.read(personaProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {});
            },
            icon: Icon(Icons.refresh_rounded),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PersonaSelectionPage()),
              ),
              child: Container(
                key: _personaKey,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    const Text(
                      'ACTIVE PERSONA',
                      style: TextStyle(
                        letterSpacing: 2,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      personaNotifier.personaName,
                      style: const TextStyle(
                        color: AppTheme.cyanNeon,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.edit, size: 12, color: Colors.white38),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DeviceInfoCard(key: _deviceKey),
            const SizedBox(height: 16),
            const Text(
              'QUICK ACTIONS',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: ActionCard(
                    key: _syncKey,
                    label: 'QUICK SYNC',
                    icon: Icons.sync,
                    color: AppTheme.cyanNeon,
                    onTap: _showQuickSyncInfo,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ActionCard(
                    label: 'PERMISSIONS',
                    icon: Icons.security,
                    color: AppTheme.magentaNeon,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PermissionsPage(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ActionCard(
              key: _hubKey,
              label: 'SOFTWARE HUB',
              icon: Icons.apps,
              color: AppTheme.blueNeon,
              isWide: true,
              onTap: () async {
                if (persona == AppPersona.basic) {
                  showGlassDialog(
                    context: context,
                    title: 'Access Denied',
                    content: const Text(
                      'Software Hub access requires POWER or SUPER user persona. \n\nModifying system applications and installing third-party tools carries risks of system instability.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'ABORT',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.blueNeon,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PersonaSelectionPage(),
                            ),
                          );
                        },
                        child: const Text('UPGRADE'),
                      ),
                    ],
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SoftwareHubPage()),
                  );
                }
              },
            ),

            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'RECENT ACTIVITY',
                  style: TextStyle(
                    letterSpacing: 2,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ActivityLogPage()),
                  ),
                  child: const Text(
                    'VIEW ALL',
                    style: TextStyle(
                      color: AppTheme.cyanNeon,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              '[Showing Last 3 Records]',
              style: TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.w100,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            ref.watch(activityProvider).isEmpty
                ? const GlassCard(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'No activity yet',
                          style: TextStyle(color: Colors.white38),
                        ),
                      ),
                    ),
                  )
                : Column(
                  spacing: 5,
                    children: ref.watch(activityProvider).take(3).map((log) {
                      return GlassListTile(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ActivityLogPage(),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor:
                              (log.success
                                      ? AppTheme.cyanNeon
                                      : AppTheme.alertRed)
                                  .withValues(alpha: 0.1),
                          child: Icon(
                            log.success ? Icons.history : Icons.error_outline,
                            size: 20,
                            color: log.success
                                ? AppTheme.cyanNeon
                                : AppTheme.alertRed,
                          ),
                        ),
                        title: Text(
                          log.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          DateFormat(
                            'MMM dd, HH:mm',
                          ).format(DateTime.parse(log.timestamp)),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                        trailing: Icon(
                          log.success
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          color: log.success
                              ? AppTheme.successGreen
                              : AppTheme.alertRed,
                          size: 18,
                        ),
                      );
                    }).toList(),
                  ),
          ],
        ),
      ),
    );
  }
}

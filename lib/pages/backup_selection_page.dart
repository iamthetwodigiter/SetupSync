import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:setupsync/pages/settings_page.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/neon_button.dart';
import 'application_selection_page.dart';
import 'package:line_icons/line_icons.dart';
import 'data_selection_page.dart';
import '../services/sync_workflow_service.dart';
import 'whatsapp_migration_page.dart';

class BackupSelectionPage extends ConsumerWidget {
  const BackupSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Backup'),
        actions: [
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GlassCard(
              opacity: 0.1,
              child: Text(
                'Select the data categories you want to synchronize. Secure local storage is used for all backups.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 30),
            _CategoryTile(
              icon: Icons.apps,
              title: 'Applications',
              count: 'Manage APK Archiving',
              color: AppTheme.blueNeon,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ApplicationSelectionPage(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _CategoryTile(
              icon: Icons.message,
              title: 'SMS Messages',
              count: 'Secure JSON Export',
              color: Colors.amber,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DataSelectionPage(type: DataType.sms),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _CategoryTile(
              icon: Icons.call,
              title: 'Call Logs',
              count: 'History & Metadata',
              color: AppTheme.magentaNeon,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const DataSelectionPage(type: DataType.callLog),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _CategoryTile(
              icon: Icons.contact_page_rounded,
              title: 'Contacts',
              count: 'VCF & JSON Format',
              color: AppTheme.cyanNeon,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const DataSelectionPage(type: DataType.contact),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _CategoryTile(
              icon: LineIcons.whatSApp,
              title: 'WhatsApp Utilities',
              count: 'Media & State Engine',
              color: const Color(0xFF25D366),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const WhatsAppMigrationPage(isRestore: false),
                ),
              ),
            ),
            const SizedBox(height: 40),
            NeonButton(
              label: 'COMPREHENSIVE BACKUP',
              onPressed: () => ref
                  .read(syncWorkflowServiceProvider)
                  .runComprehensiveBackup(context),
              color: AppTheme.cyanNeon,
              icon: Icons.backup,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String count;
  final Color color;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Icon(
              Icons.chevron_right,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

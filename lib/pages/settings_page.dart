import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:setupsync/core/constants.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/persona_service.dart';
import '../services/settings_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _launchUrl() async {
    if (await canLaunchUrl(Uri.parse(AppConstants.portfolioUrl))) {
      await launchUrl(Uri.parse(AppConstants.portfolioUrl));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentPersona = ref.watch(personaProvider);
    final notifier = ref.read(personaProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('System Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'USER PERSONA',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _PersonaSelectionTile(
              persona: AppPersona.basic,
              current: currentPersona,
              title: 'BASIC ACCESS',
              desc: 'Reliable, safe, and automated backups.',
              color: AppTheme.successGreen,
              onTap: () => notifier.setPersona(AppPersona.basic),
            ),
            const SizedBox(height: 12),
            _PersonaSelectionTile(
              persona: AppPersona.power,
              current: currentPersona,
              title: 'POWER ACCESS',
              desc: 'Enables shell visibility and custom options.',
              color: AppTheme.cyanNeon,
              onTap: () => notifier.setPersona(AppPersona.power),
            ),
            const SizedBox(height: 12),
            _PersonaSelectionTile(
              persona: AppPersona.superUser,
              current: currentPersona,
              title: 'SUPER USER (ROOT)',
              desc: 'Experimental. Full System UID 0 access.',
              color: AppTheme.magentaNeon,
              onTap: () => notifier.setPersona(AppPersona.superUser),
            ),
            const SizedBox(height: 40),
            const Text(
              'SECURITY',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GlassListTile(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              title: const Text(
                'CUSTOM ENCRYPTION KEY',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Used for encrypting/decrypting backups.',
                style: TextStyle(fontSize: 11),
              ),
              trailing: Icon(Icons.edit, color: AppTheme.cyanNeon, size: 20),
              onTap: () => _showEncryptionKeyDialog(context, ref),
            ),
            const SizedBox(height: 10),
            Row(
              children: const [
                Icon(Icons.info, color: AppTheme.cyanNeon),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'It is strongly advised to use a custom encryption key of your own. If left blank, the less secure default key will be used.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            const Text(
              'SYSTEM DEBUG',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GlassListTile(
              onTap: () async {
                ref.read(debugModeProvider.notifier).state = !ref.read(
                  debugModeProvider,
                );
                await SettingsService.setDebugMode(ref.read(debugModeProvider));
              },
              title: const Text(
                'VERBOSE DEBUGGING',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Record and display detailed system logs during synchronization.',
                style: TextStyle(fontSize: 11),
              ),
              trailing: GlassSwitch(
                value: ref.watch(debugModeProvider),
                onChanged: (v) async {
                  await SettingsService.setDebugMode(v);
                  ref.read(debugModeProvider.notifier).state = v;
                },
                activeColor: AppTheme.cyanNeon,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            const SizedBox(height: 20),
            const Divider(color: Colors.white10),
            const SizedBox(height: 20),
            const Text(
              'APP INFORMATION',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              borderRadius: BorderRadius.circular(15),
              child: Column(
                children: [
                  _buildInfoRow('VERSION', AppConstants.appVersion),
                  const Divider(color: Colors.white10),
                  _buildInfoRow('DEVELOPER', 'thetwodigiter'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassListTile(
              padding: EdgeInsets.only(left: 10),
              onTap: _launchUrl,
              title: Text(
                'Explore More',
                style: TextStyle(
                  color: AppTheme.cyanNeon,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: Icon(Icons.arrow_forward, color: AppTheme.cyanNeon),
            ),
          ],
        ),
      ),
    );
  }

  void _showEncryptionKeyDialog(BuildContext context, WidgetRef ref) {
    final currentKey = ref.read(encryptionKeyProvider);
    final controller = TextEditingController(text: currentKey);
    bool obscure = true;

    showGlassDialog(
      context: context,
      title: 'Encryption Key',
      content: StatefulBuilder(
        builder: (context, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter a custom encryption key. Leave blank to use the less secure default key. You will need this key to restore backups.',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: 'Enter key',
                  hintText: currentKey.isEmpty ? '' : currentKey,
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
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
        ),
        TextButton(
          onPressed: () async {
            await SettingsService.setEncryptionKey(controller.text);
            ref.read(encryptionKeyProvider.notifier).state = controller.text;
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('SAVE', style: TextStyle(color: AppTheme.cyanNeon)),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _PersonaSelectionTile extends StatelessWidget {
  final AppPersona persona;
  final AppPersona current;
  final String title;
  final String desc;
  final Color color;
  final VoidCallback onTap;

  const _PersonaSelectionTile({
    required this.persona,
    required this.current,
    required this.title,
    required this.desc,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = persona == current;

    return InkWell(
      onTap: onTap,
      child: GlassCard(
        borderColor: isSelected ? color : Colors.transparent,
        opacity: isSelected ? 0.15 : 0.05,
        child: Row(
          children: [
            Container(
              width: 12,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected ? color : Colors.white10,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : Colors.white,
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}

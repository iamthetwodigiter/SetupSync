import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/persona_service.dart';

class PersonaSelectionPage extends ConsumerWidget {
  const PersonaSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentPersona = ref.watch(personaProvider);
    final personaNotifier = ref.read(personaProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Change Persona')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'SELECT ACCESS LEVEL',
            style: TextStyle(
              letterSpacing: 2,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _PersonaTile(
            title: 'BASIC',
            desc: 'Standard backups with safe, automated defaults.',
            icon: Icons.person_outline,
            color: Colors.white,
            isSelected: currentPersona == AppPersona.basic,
            onTap: () => personaNotifier.setPersona(AppPersona.basic),
          ),
          const SizedBox(height: 16),
          _PersonaTile(
            title: 'POWER USER',
            desc: 'Enables shell visibility and custom backup options.',
            icon: Icons.bolt,
            color: AppTheme.blueNeon,
            isSelected: currentPersona == AppPersona.power,
            onTap: () => personaNotifier.setPersona(AppPersona.power),
          ),
          const SizedBox(height: 16),
          _PersonaTile(
            title: 'SUPER USER',
            desc: 'Full System Root access enabled. Proceed with caution.',
            icon: Icons.security,
            color: AppTheme.magentaNeon,
            isSelected: currentPersona == AppPersona.superUser,
            onTap: () => personaNotifier.setPersona(AppPersona.superUser),
          ),
        ],
      ),
    );
  }
}

class _PersonaTile extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _PersonaTile({
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.05),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 0,
                  ),
                ]
              : [],
        ),
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected) Icon(Icons.check_circle, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

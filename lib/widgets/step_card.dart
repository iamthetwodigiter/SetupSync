import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'glass_widgets.dart';
import 'neon_button.dart';

class StepCard extends StatelessWidget {
  final int stepIndex;
  final int currentStep;
  final String title;
  final String desc;
  final VoidCallback onAction;
  final String actionLabel;
  final bool isProcessing;

  const StepCard({
    super.key,
    required this.stepIndex,
    required this.currentStep,
    required this.title,
    required this.desc,
    required this.onAction,
    required this.actionLabel,
    required this.isProcessing,
  });

  @override
  Widget build(BuildContext context) {
    bool isPast = currentStep > stepIndex;
    bool isActive = currentStep == stepIndex;
    bool isFuture = currentStep < stepIndex;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        opacity: isActive ? 0.2 : 0.05,
        borderColor: isActive ? AppTheme.cyanNeon : AppTheme.surfaceLighter,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPast
                      ? Icons.check_circle
                      : (isActive ? Icons.radio_button_checked : Icons.circle_outlined),
                  color: isPast
                      ? AppTheme.successGreen
                      : (isActive ? AppTheme.cyanNeon : Colors.white24),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isFuture ? Colors.white38 : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            if (!isFuture) ...[
              const SizedBox(height: 8),
              Text(desc, style: const TextStyle(fontSize: 12, color: Colors.white70)),
              const SizedBox(height: 12),
              if (isActive)
                isProcessing
                    ? const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(color: AppTheme.cyanNeon),
                      )
                    : NeonButton(
                        label: actionLabel,
                        onPressed: onAction,
                        color: AppTheme.cyanNeon,
                        fullWidth: false,
                      ),
            ]
          ],
        ),
      ),
    );
  }
}

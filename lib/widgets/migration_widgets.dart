import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/migration_step.dart';

class StepCard extends StatelessWidget {
  final int index;
  final MigrationStep step;
  final bool isProcessing;
  final bool stepCompleted;
  final VoidCallback onNext;

  const StepCard({
    super.key,
    required this.index,
    required this.step,
    required this.isProcessing,
    required this.stepCompleted,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.cyanNeon.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'STEP ${index + 1}',
            style: const TextStyle(
              color: AppTheme.cyanNeon,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            step.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            step.description,
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.cyanNeon,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed:
                  isProcessing
                      ? null
                      : (stepCompleted ? onNext : step.action),
              child:
                  isProcessing
                      ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                      : Text(
                        stepCompleted ? 'NEXT PHASE' : step.actionLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

class CompletionCard extends StatelessWidget {
  final bool isRestore;
  final VoidCallback onReturn;

  const CompletionCard({
    super.key,
    required this.isRestore,
    required this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.successGreen.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.successGreen, size: 64),
          const SizedBox(height: 20),
          const Text(
            'SUCCESS',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.successGreen,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isRestore
                ? 'Your WhatsApp data has been fully reconstructed. You can now login and restore locally.'
                : 'A safe local mirror of your WhatsApp data is now available in SetupSync/Backups.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 32),
          TextButton(
            onPressed: onReturn,
            child: const Text(
              'RETURN TO HOME',
              style: TextStyle(
                color: AppTheme.successGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

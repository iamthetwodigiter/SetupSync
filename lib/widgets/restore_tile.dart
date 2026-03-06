import 'package:flutter/material.dart';
import 'glass_widgets.dart';

class RestoreTile extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool isLocked;
  final Widget? trailing;

  const RestoreTile({
    super.key,
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
    required this.onTap,
    this.onDelete,
    this.trailing,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8).copyWith(right: 0),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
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
            if (isLocked)
              const Padding(
                padding: EdgeInsets.only(right: 8.0),
                child: Icon(Icons.lock, size: 14, color: Colors.white24),
              ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.white38),
                onPressed: onDelete,
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              )
            else if (trailing != null)
              trailing!
            else
              const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Colors.white24,
              ),
          ],
        ),
      ),
    );
  }
}

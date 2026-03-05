import 'package:flutter/material.dart';

class MigrationStep {
  final String title;
  final IconData icon;
  final String description;
  final String actionLabel;
  final VoidCallback action;

  MigrationStep({
    required this.title,
    required this.icon,
    required this.description,
    required this.actionLabel,
    required this.action,
  });
}

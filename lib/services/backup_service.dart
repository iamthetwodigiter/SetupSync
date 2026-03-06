import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import '../models/backup_record.dart';
import '../core/constants.dart';
import 'encryption_service.dart';
import 'settings_service.dart';

class BackupService {
  static const String boxName = AppConstants.hiveBackupsBox;
  static const String baseDir = AppConstants.backupRootPath;

  static Future<void> init() async {
    await Hive.openBox(boxName);
  }

  static Future<BackupRecord?> saveBackup({
    required String category,
    required String content,
    required int recordCount,
  }) async {
    try {
      final now = DateTime.now();
      final fileName = '${category.toLowerCase()}_${now.millisecondsSinceEpoch}.ssync';
      final dirPath = p.join(baseDir, category);
      final filePath = p.join(dirPath, fileName);

      // Ensure directory exists
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      // Encrypt and write file
      final file = File(filePath);
      final key = SettingsService.getEncryptionKey();
      final encryptedContent = EncryptionService.encryptString(content, key);
      await file.writeAsString(encryptedContent);

      // Create record
      final record = BackupRecord(
        id: now.millisecondsSinceEpoch.toString(),
        category: category,
        fileName: fileName,
        filePath: filePath,
        timestamp: now.toIso8601String(),
        recordCount: recordCount,
        sizeInKb: (await file.length()) / 1024,
      );

      // Save to Hive
      final box = Hive.box(boxName);
      await box.add(record.toMap());

      return record;
    } catch (e) {
      debugPrint('Backup Save Error: $e');
      return null;
    }
  }

  static Future<void> registerFileBackup({
    required String category,
    required String filePath,
    required String fileName,
    int recordCount = 1,
    String? label,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return;

      final now = DateTime.now();
      final record = BackupRecord(
        id: now.millisecondsSinceEpoch.toString(),
        category: category,
        fileName: fileName,
        filePath: filePath,
        timestamp: now.toIso8601String(),
        recordCount: recordCount,
        sizeInKb: (await file.length()) / 1024,
        label: label,
      );

      final box = Hive.box(boxName);
      await box.add(record.toMap());
    } catch (e) {
      debugPrint('Register Backup Error: $e');
    }
  }

  static List<BackupRecord> getBackups() {
    final box = Hive.box(boxName);
    return box.values
        .map((e) => BackupRecord.fromMap(e as Map))
        .toList()
        .reversed
        .toList();
  }

  static Future<void> deleteBackupById(String id) async {
    final box = Hive.box(boxName);
    var keys = box.keys.toList();
    for (var key in keys) {
      final record = BackupRecord.fromMap(box.get(key));
      if (record.id == id) {
        try {
          final apkFile = File(record.filePath);
          if (await apkFile.exists()) await apkFile.delete();

          // Also delete associated .tar data file for Apps category
          if (record.category == 'Apps') {
            final tarPath = record.filePath.replaceAll('.apk', '.tar');
            final tarFile = File(tarPath);
            if (await tarFile.exists()) await tarFile.delete();
          }
        } catch (_) {}
        await box.delete(key);
        break;
      }
    }
  }

  static Future<void> deleteCategory(String category) async {
    final box = Hive.box(boxName);
    var keys = box.keys.toList();
    for (var key in keys) {
      final record = BackupRecord.fromMap(box.get(key));
      if (record.category == category) {
        try {
          final apkFile = File(record.filePath);
          if (await apkFile.exists()) await apkFile.delete();

          // Also delete associated .tar data file for Apps category
          if (record.category == 'Apps') {
            final tarPath = record.filePath.replaceAll('.apk', '.tar');
            final tarFile = File(tarPath);
            if (await tarFile.exists()) await tarFile.delete();
          }
        } catch (_) {}
        await box.delete(key);
      }
    }
  }
}

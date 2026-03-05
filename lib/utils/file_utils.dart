import 'dart:io';
import 'package:archive/archive_io.dart';

class FileUtils {
  static Future<int> getFolderSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    int size = 0;
    await for (var entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        size += await entity.length();
      }
    }
    return size;
  }

  static Future<void> deleteFolderTree(Directory dir) async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  static Future<void> zipFolder(String sourcePath, String destPath) async {
    var encoder = ZipFileEncoder();
    // Using level 0 for STORED equivalent (no compression) which is faster and reduces corruption risk for media
    encoder.create(destPath, level: 0);
    await encoder.addDirectory(Directory(sourcePath));
    await encoder.close();
  }

  static Future<void> verifyZip(String zipPath) async {
    final file = File(zipPath);
    if (!await file.exists()) throw Exception('Backup file not found at $zipPath.');
    
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw Exception('Backup file is empty.');
    
    // verify: true performs a full CRC check of the zip archive
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    if (archive.isEmpty) {
      throw Exception('Archive is empty or invalid.');
    }
  }

  static Future<void> unzipFolder(String sourcePath, String destPath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    for (final file in archive) {
      final filename = file.name;
      if (file.isFile) {
        final data = file.content as List<int>;
        final destFile = File('$destPath/$filename');
        await destFile.create(recursive: true);
        await destFile.writeAsBytes(data);
      } else {
        await Directory('$destPath/$filename').create(recursive: true);
      }
    }
  }
}

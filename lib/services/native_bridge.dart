import 'package:flutter/services.dart';
import '../core/constants.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel(AppConstants.methodName);

  static Future<String> backupSMS() async {
    return await _channel.invokeMethod<String>('backupSMS') ?? '[]';
  }

  static Future<bool> restoreSMS(String json) async {
    return await _channel.invokeMethod<bool>('restoreSMS', {'json': json}) ?? false;
  }

  static Future<bool> isDefaultSmsApp() async {
    return await _channel.invokeMethod<bool>('isDefaultSmsApp') ?? false;
  }

  static Future<bool> setDefaultSmsApp() async {
    return await _channel.invokeMethod<bool>('setDefaultSmsApp') ?? false;
  }

  static Future<String> backupCallLogs() async {
    return await _channel.invokeMethod<String>('backupCallLogs') ?? '[]';
  }

  static Future<bool> restoreCallLogs(String json) async {
    return await _channel.invokeMethod<bool>('restoreCallLogs', {'json': json}) ?? false;
  }

  static Future<String> backupContacts() async {
    return await _channel.invokeMethod<String>('backupContacts') ?? '[]';
  }

  static Future<bool> restoreContacts(String json) async {
    return await _channel.invokeMethod<bool>('restoreContacts', {'json': json}) ?? false;
  }

  static Future<String> backupApps(List<Map<String, dynamic>> configurations) async {
    return await _channel.invokeMethod<String>('backupApps', {
      'configurations': configurations,
    }) ?? '[]';
  }

  static Future<String> getAllApps() async {
    return await _channel.invokeMethod<String>('getAllApps') ?? '[]';
  }

  static Future<bool> toggleAppStatus(String packageName, bool enable) async {
    return await _channel.invokeMethod<bool>('toggleAppStatus', {
      'package': packageName,
      'enable': enable,
    }) ?? false;
  }

  static Future<bool> restoreApp(String path, {bool includeData = false}) async {
    return await _channel.invokeMethod<bool>('restoreApp', {
      'path': path,
      'includeData': includeData,
    }) ?? false;
  }

  static Future<bool> isAppInstalled(String packageName) async {
    return await _channel.invokeMethod<bool>('isAppInstalled', {'package': packageName}) ?? false;
  }

  static Future<int> getFolderSize(String path) async {
    final res = await _channel.invokeMethod('getFolderSize', {'path': path});
    return (res as num?)?.toInt() ?? 0;
  }

  static Future<bool> zipFolder(String sourcePath, String destPath) async {
    return await _channel.invokeMethod<bool>('zipFolder', {'source': sourcePath, 'dest': destPath}) ?? false;
  }

  static Future<bool> verifyZip(String zipPath) async {
    return await _channel.invokeMethod<bool>('verifyZip', {'path': zipPath}) ?? false;
  }

  static Future<bool> unzipFolder(String sourcePath, String destPath) async {
    return await _channel.invokeMethod<bool>('unzipFolder', {'source': sourcePath, 'dest': destPath}) ?? false;
  }

  static Future<bool> deleteFolderTree(String path) async {
    return await _channel.invokeMethod<bool>('deleteFolderTree', {'path': path}) ?? false;
  }

  static Future<bool> uninstallApp(String packageName) async {
    return await _channel.invokeMethod<bool>('uninstallApp', {'package': packageName}) ?? false;
  }

  static Future<void> showNotification(String title, String message) async {
    await _channel.invokeMethod('showNotification', {
      'title': title,
      'message': message,
    });
  }

  static Future<Map<String, dynamic>> getStorageInfo() async {
    final Map<dynamic, dynamic>? result = await _channel.invokeMethod('getStorageInfo');
    return result?.cast<String, dynamic>() ?? {'totalStorage': 0, 'availStorage': 0};
  }

  static Future<Map<String, dynamic>> getRamInfo() async {
    final Map<dynamic, dynamic>? result = await _channel.invokeMethod('getRamInfo');
    return result?.cast<String, dynamic>() ?? {'totalRam': 0, 'availRam': 0};
  }
}

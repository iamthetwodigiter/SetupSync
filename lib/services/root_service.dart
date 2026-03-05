import 'package:flutter/services.dart';
import '../core/constants.dart';

class RootService {
  static const MethodChannel _channel = MethodChannel(AppConstants.methodName);

  static Future<bool> isRooted() async {
    return await _channel.invokeMethod<bool>('isRooted') ?? false;
  }

  static Future<String> execute(String command, {bool useRoot = false}) async {
    return await _channel.invokeMethod<String>('executeShell', {
      'command': command,
      'useRoot': useRoot,
    }) ?? '';
  }

  static Future<bool> disableApp(String packageName) async {
    final result = await execute('pm disable-user $packageName', useRoot: true);
    return !result.contains('Error');
  }

  static Future<bool> enableApp(String packageName) async {
    final result = await execute('pm enable $packageName', useRoot: true);
    return !result.contains('Error');
  }
}

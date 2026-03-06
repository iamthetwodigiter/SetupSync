import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

final rootStatusProvider = StateNotifierProvider<RootStatusNotifier, bool>((ref) {
  return RootStatusNotifier();
});

class RootStatusNotifier extends StateNotifier<bool> {
  RootStatusNotifier() : super(false) {
    checkStatus();
  }

  Future<void> checkStatus() async {
    try {
      final rooted = await RootService.isRooted();
      state = rooted;
    } catch (_) {
      state = false;
    }
  }

  void updateStatus(bool status) {
    state = status;
  }
}

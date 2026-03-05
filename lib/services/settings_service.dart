import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:setupsync/core/constants.dart';

class SettingsService {
  static late Box _box;

  static Future<void> init() async {
    await Hive.openBox(AppConstants.hiveSettingsBox);
    _box = Hive.box(AppConstants.hiveSettingsBox);
  }

  static bool isDebugMode() {
    return _box.get(AppConstants.debugKey, defaultValue: false);
  }

  static Future<void> setDebugMode(bool value) async {
    await _box.put(AppConstants.debugKey, value);
  }

  static String getEncryptionKey() {
    return _box.get(
      AppConstants.encryptionKeyString,
      defaultValue: 'default_setupsync_master_key_v1',
    );
  }

  static Future<void> setEncryptionKey(String value) async {
    await _box.put(AppConstants.encryptionKeyString, value);
  }

  static List<String> getCustomSources() {
    return _box
            .get(AppConstants.customSourcesKey, defaultValue: <String>[])
            ?.cast<String>() ??
        [];
  }

  static Future<void> addCustomSource(String jsonString) async {
    final sources = getCustomSources().toList();
    sources.add(jsonString);
    await _box.put(AppConstants.customSourcesKey, sources);
  }

  static int getActivePersonaIndex() {
    return _box.get(AppConstants.activePersonaKey, defaultValue: 0);
  }

  static Future<void> setActivePersonaIndex(int index) async {
    await _box.put(AppConstants.activePersonaKey, index);
  }

  static bool hasSeenTutorial() {
    return _box.get(AppConstants.hasSeenTutorialKey, defaultValue: false);
  }

  static Future<void> setHasSeenTutorial(bool value) async {
    await _box.put(AppConstants.hasSeenTutorialKey, value);
  }
}

final debugModeProvider = StateProvider<bool>((ref) {
  return SettingsService.isDebugMode();
});

final encryptionKeyProvider = StateProvider<String>((ref) {
  return SettingsService.getEncryptionKey();
});

import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';

class ActivityLog {
  final String title;
  final String description;
  final String timestamp;
  final bool success;
  final String? sessionId;

  ActivityLog({
    required this.title,
    required this.description,
    required this.timestamp,
    this.success = true,
    this.sessionId,
  });

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'timestamp': timestamp,
    'success': success,
    'sessionId': sessionId,
  };

  factory ActivityLog.fromMap(Map<dynamic, dynamic> map) => ActivityLog(
    title: map['title'] ?? '',
    description: map['description'] ?? '',
    timestamp: map['timestamp'] ?? '',
    success: map['success'] ?? true,
    sessionId: map['sessionId'],
  );
}

class ActivityService {
  static const String boxName = AppConstants.hiveActivityBox;

  static Future<void> init() async {
    await Hive.openBox(boxName);
  }

  static Future<void> log(String title, String description, {bool success = true, String? sessionId}) async {
    final box = Hive.box(boxName);
    final log = ActivityLog(
      title: title,
      description: description,
      timestamp: DateTime.now().toIso8601String(),
      success: success,
      sessionId: sessionId,
    );
    await box.add(log.toMap());
  }

  static List<ActivityLog> getLogs() {
    final box = Hive.box(boxName);
    return box.values.map((e) => ActivityLog.fromMap(e as Map)).toList().reversed.toList();
  }

  static Future<void> deleteLog(int reversedIndex) async {
    final box = Hive.box(boxName);
    final actualIndex = box.length - 1 - reversedIndex;
    if (actualIndex >= 0 && actualIndex < box.length) {
      await box.deleteAt(actualIndex);
    }
  }

  static Future<void> clearAll() async {
    final box = Hive.box(boxName);
    await box.clear();
  }
}

final activityProvider = NotifierProvider<ActivityNotifier, List<ActivityLog>>(() {
  return ActivityNotifier();
});

class ActivityNotifier extends Notifier<List<ActivityLog>> {
  @override
  List<ActivityLog> build() {
    return ActivityService.getLogs();
  }

  Future<void> log(String title, String description, {bool success = true, String? sessionId}) async {
    await ActivityService.log(title, description, success: success, sessionId: sessionId);
    state = ActivityService.getLogs();
  }

  Future<void> delete(int index) async {
    await ActivityService.deleteLog(index);
    state = ActivityService.getLogs();
  }

  Future<void> clear() async {
    await ActivityService.clearAll();
    state = [];
  }
  
  void refresh() {
    state = ActivityService.getLogs();
  }
}

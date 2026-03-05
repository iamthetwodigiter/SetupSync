import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';

class SessionLog {
  final String sessionId;
  final String message;
  final String timestamp;
  final String level; // INFO, WARN, ERROR, DEBUG

  SessionLog({
    required this.sessionId,
    required this.message,
    required this.timestamp,
    this.level = 'INFO',
  });

  Map<String, dynamic> toMap() => {
    'sessionId': sessionId,
    'message': message,
    'timestamp': timestamp,
    'level': level,
  };

  factory SessionLog.fromMap(Map<dynamic, dynamic> map) => SessionLog(
    sessionId: map['sessionId'] ?? '',
    message: map['message'] ?? '',
    timestamp: map['timestamp'] ?? '',
    level: map['level'] ?? 'INFO',
  );
}

class LogService {
  static const String boxName = AppConstants.hiveSessionsBox;
  static String? _currentSessionId;

  static Future<void> init() async {
    await Hive.openBox(boxName);
  }

  static void startSession(String id) {
    _currentSessionId = id;
  }

  static void stopSession() {
    _currentSessionId = null;
  }

  static Future<void> log(String message, {String level = 'INFO'}) async {
    if (_currentSessionId == null) return;
    
    final box = Hive.box(boxName);
    final log = SessionLog(
      sessionId: _currentSessionId!,
      message: message,
      timestamp: DateTime.now().toIso8601String(),
      level: level,
    );
    await box.add(log.toMap());
  }

  static List<SessionLog> getLogsForSession(String sessionId) {
    if (!Hive.isBoxOpen(boxName)) return [];
    final box = Hive.box(boxName);
    return box.values
        .map((e) => SessionLog.fromMap(e as Map))
        .where((e) => e.sessionId == sessionId)
        .toList();
  }

  static Future<void> clearAll() async {
    await Hive.box(boxName).clear();
  }
}

final sessionLogsProvider = NotifierProvider.family<SessionLogsNotifier, List<SessionLog>, String>(() {
  return SessionLogsNotifier();
});

class SessionLogsNotifier extends FamilyNotifier<List<SessionLog>, String> {
  @override
  List<SessionLog> build(String arg) {
    return LogService.getLogsForSession(arg);
  }

  Future<void> add(String message, {String level = 'INFO'}) async {
    await LogService.log(message, level: level);
    state = LogService.getLogsForSession(arg);
  }
}

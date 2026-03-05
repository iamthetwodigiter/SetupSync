import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/theme.dart';
import 'pages/main_scaffold.dart';
import 'services/activity_service.dart';
import 'services/backup_service.dart';
import 'services/settings_service.dart';
import 'services/log_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await ActivityService.init();
  await BackupService.init();
  await SettingsService.init();
  await LogService.init();
  runApp(
    const ProviderScope(
      child: SetupSyncApp(),
    ),
  );
}

class SetupSyncApp extends StatelessWidget {
  const SetupSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SetupSync',
      theme: AppTheme.darkTheme,
      home: const MainScaffold(),
    );
  }
}

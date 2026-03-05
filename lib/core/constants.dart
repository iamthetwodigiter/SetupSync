class AppConstants {
  static const String appName = 'SetupSync';
  static const String methodName = 'app.thetwodigiter.setupsync/native';
  static const String appVersion = 'v1.0.0';
  
  // Storage Keys / Box Names
  static const String hiveActivityBox = 'activity_logs';
  static const String hiveSessionsBox = 'session_logs';
  static const String hiveSettingsBox = 'settings';
  static const String hiveBackupsBox = 'backup_records';
  static const String activePersonaKey = 'active_persona';
  static const String customSourcesKey = 'custom_sources';
  static const String debugKey = 'debug_mode';
  static const String encryptionKeyString = 'encryption_key';
  static const String hasSeenTutorialKey = 'has_seen_tutorial';
  
  // Paths
  static const String appRootPath = '/storage/emulated/0/SetupSync';
  static const String downloadPath = '$appRootPath/Downloads';
  static const String backupRootPath = '$appRootPath/Backups';
  static const String appBackupPath = '$backupRootPath/Apps';
  static const String whatsappBackupZipPath = '$backupRootPath/WhatsApp_Backup.zip';
  
  // Packages
  static const String whatsappPackageName = 'com.whatsapp';

  // UI Strings
  static const String backupRestoreProcess = 'Sync Progress';
  static const String dataRecovery = 'Data Recovery';
  static const String systemBackup = 'System Backup';

  // Portfolio
  static const String portfolioUrl = 'https://www.thetwodigiter.app';
}

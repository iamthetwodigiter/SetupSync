import 'package:permission_handler/permission_handler.dart';
import 'root_service.dart';
import 'native_bridge.dart';

class PermissionService {
  static Future<Map<String, bool>> checkPermissions() async {
    final permissions = [
      Permission.storage,
      Permission.sms,
      Permission.contacts,
      Permission.phone,
      Permission.notification,
    ];

    Map<String, bool> status = {};
    for (var p in permissions) {
      status[p.toString()] = await p.isGranted;
    }
    
    // Check root status
    status['root'] = await RootService.isRooted();
    
    // Check default SMS status
    status['defaultSms'] = await NativeBridge.isDefaultSmsApp();
    
    return status;
  }

  static double calculatePermissionScore(Map<String, bool> status) {
    if (status.isEmpty) return 0.0;
    // Exclude root from score
    final systemKeys = status.keys.where((k) => k != 'root');
    if (systemKeys.isEmpty) return 0.0;
    int granted = systemKeys.where((k) => status[k] == true).length;
    return granted / systemKeys.length;
  }
}

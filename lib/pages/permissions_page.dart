import 'package:flutter/material.dart';
import 'package:setupsync/pages/settings_page.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../services/permission_service.dart';
import '../services/native_bridge.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  Map<String, bool> _status = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final status = await PermissionService.checkPermissions();
    if (mounted) {
      setState(() {
        _status = status;
        _loading = false;
      });
    }
  }

  Widget _permissionCards({
    required String title,
    required bool trailingCondition,
    required Function trailingElseOnPressed,
  }) {
    return GlassListTile(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      title: Text(title, style: TextStyle(fontSize: 16)),
      trailing: trailingCondition
          ? const Icon(Icons.check_circle, color: AppTheme.successGreen)
          : TextButton(
              onPressed: () async {
                trailingElseOnPressed();
              },
              child: const Text(
                'GRANT',
                style: TextStyle(
                  color: AppTheme.cyanNeon,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.cyanNeon),
        ),
      );
    }

    double score = PermissionService.calculatePermissionScore(_status);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 10,
          children: [
            GlassCard(
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 125,
                        height: 125,
                        child: CircularProgressIndicator(
                          value: score,
                          strokeWidth: 10,
                          backgroundColor: Colors.white10,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            score > 0.8
                                ? AppTheme.successGreen
                                : (score > 0.5
                                      ? Colors.amber
                                      : AppTheme.alertRed),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            '${(score * 100).toInt()}%',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            'ACCESSIBILITY',
                            style: TextStyle(fontSize: 10, letterSpacing: 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Permission Status Analysis',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    score > 0.8
                        ? 'SYSTEM ACCESS OPTIMIZED'
                        : 'SYSTEM ACCESS LIMITED',
                    style: TextStyle(
                      fontSize: 12,
                      color: score > 0.8
                          ? AppTheme.successGreen
                          : AppTheme.alertRed,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  TextButton(
                    onPressed: _refresh,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: Text('Refresh'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _permissionCards(
              title: 'Storage Access',
              trailingCondition:
                  _status[Permission.storage.toString()] ?? false,
              trailingElseOnPressed: () async {
                await Permission.storage.request();
                _refresh();
              },
            ),
            _permissionCards(
              title: 'Messaging Access',
              trailingCondition: _status[Permission.sms.toString()] ?? false,
              trailingElseOnPressed: () async {
                await Permission.sms.request();
                _refresh();
              },
            ),
            _permissionCards(
              title: 'Default SMS Handler',
              trailingCondition: _status['defaultSms'] ?? false,
              trailingElseOnPressed: () async {
                final result = await NativeBridge.setDefaultSmsApp();
                if (result) _refresh();
              },
            ),
            _permissionCards(
              title: 'Contact Sync',
              trailingCondition:
                  _status[Permission.contacts.toString()] ?? false,
              trailingElseOnPressed: () async {
                await Permission.contacts.request();
                _refresh();
              },
            ),
            _permissionCards(
              title: 'Call Log Access',
              trailingCondition: _status[Permission.phone.toString()] ?? false,
              trailingElseOnPressed: () async {
                await Permission.phone.request();
                _refresh();
              },
            ),
            const SizedBox(height: 5),
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SUPERUSER MODE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        (_status['root'] ?? false)
                            ? 'ROOT ACCESS ALLOWED'
                            : 'STANDARD OPERATING MODE',
                        style: TextStyle(
                          fontSize: 10,
                          color: (_status['root'] ?? false)
                              ? AppTheme.magentaNeon
                              : Colors.white38,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    (_status['root'] ?? false)
                        ? Icons.security
                        : Icons.shield_outlined,
                    color: (_status['root'] ?? false)
                        ? AppTheme.magentaNeon
                        : Colors.white24,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:setupsync/services/root_service.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/resource_bar.dart';
import '../core/theme.dart';
import '../services/native_bridge.dart';
import 'package:device_info_plus/device_info_plus.dart';

class DeviceInfoCard extends StatefulWidget {
  const DeviceInfoCard({super.key});

  @override
  State<DeviceInfoCard> createState() => _DeviceInfoCardState();
}

class _DeviceInfoCardState extends State<DeviceInfoCard> {
  Map<String, dynamic> _info = {};
  bool _loading = true;
  bool _isRooted = false;

  @override
  void initState() {
    super.initState();
    _fetchInfo();
  }

  Future<void> _fetchInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo =
          await deviceInfo.androidInfo.timeout(const Duration(seconds: 5));

      final storageInfo =
          await NativeBridge.getStorageInfo().timeout(const Duration(seconds: 5));
      final ramInfo =
          await NativeBridge.getRamInfo().timeout(const Duration(seconds: 5));

      final rootStatus =
          await RootService.isRooted().timeout(const Duration(seconds: 3));

      if (mounted) {
        setState(() {
          _info = {
            'model': androidInfo.name,
            'manufacturer': androidInfo.manufacturer,
            'brand': androidInfo.brand,
            'device': androidInfo.device,
            'product': androidInfo.product,
            'sdkInt': androidInfo.version.sdkInt,
            'release': androidInfo.version.release,
            'codename': androidInfo.product,
            'securityPatch': androidInfo.version.securityPatch,
            'totalRam': ramInfo['totalRam'],
            'availRam': ramInfo['availRam'],
            'totalStorage': storageInfo['totalStorage'],
            'availStorage': storageInfo['availStorage'],
          };
          _isRooted = rootStatus;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch info error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _formatSize(dynamic size) {
    if (size == null) return '0.0 GB';
    final double bytes = (size as num).toDouble();
    if (bytes > 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  String _getBrandLogo(String manufacturer) {
    final m = manufacturer.toLowerCase();
    if (m.contains('samsung')) return 'assets/images/samsung.png';
    if (m.contains('google')) return 'assets/images/google.png';
    if (m.contains('oneplus')) return 'assets/images/oneplus.png';
    if (m.contains('xiaomi')) return 'assets/images/xiaomi.png';
    if (m.contains('oppo')) return 'assets/images/oppo.png';
    if (m.contains('vivo')) return 'assets/images/vivo.png';
    if (m.contains('realme')) return 'assets/images/realme.png';
    if (m.contains('motorola')) return 'assets/images/motorola.png';
    if (m.contains('huawei')) return 'assets/images/huawei.png';
    return 'assets/images/android.png';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final totalRam = _info['totalRam'] ?? 0;
    final availRam = _info['availRam'] ?? 0;
    final usedRam = totalRam - availRam;
    final ramValue = totalRam > 0 ? (usedRam / totalRam) : 0.0;

    final totalStorage = _info['totalStorage'] ?? 0;
    final availStorage = _info['availStorage'] ?? 0;
    final usedStorage = totalStorage - availStorage;
    final storageValue = totalStorage > 0 ? (usedStorage / totalStorage) : 0.0;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SYSTEM STATUS: ACTIVE',
                style: TextStyle(
                  color: AppTheme.cyanNeon,
                  letterSpacing: 2,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _isRooted
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.successGreen.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 5,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: AppTheme.successGreen,
                            size: 16,
                          ),
                          Text(
                            'Rooted',
                            style: TextStyle(
                              color: AppTheme.successGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Icon(Icons.bolt, size: 16, color: AppTheme.cyanNeon),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Image.asset(
                _getBrandLogo(_info['manufacturer'] ?? ''),
                height: 24,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.android, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${_info['manufacturer']} ${_info['model']}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                  maxLines: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _InfoLabel(
                label: 'OS',
                value: 'Android ${_info['release']} (SDK ${_info['sdkInt']})',
              ),
              _InfoLabel(
                label: 'SECURITY',
                value: _info['securityPatch'] ?? 'N/A',
              ),
              _InfoLabel(label: 'CODENAME', value: _info['codename'] ?? 'N/A'),
            ],
          ),

          const SizedBox(height: 24),
          ResourceBar(
            label: 'Storage Usage',
            value: storageValue.toDouble(),
            color: AppTheme.magentaNeon,
            desc: '${_formatSize(usedStorage)} / ${_formatSize(totalStorage)}',
          ),
          const SizedBox(height: 16),
          ResourceBar(
            label: 'RAM Usage',
            value: ramValue.toDouble(),
            color: AppTheme.cyanNeon,
            desc: '${_formatSize(usedRam)} / ${_formatSize(totalRam)}',
          ),
        ],
      ),
    );
  }
}

class _InfoLabel extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLabel({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 8,
            color: Colors.white.withValues(alpha: 0.3),
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

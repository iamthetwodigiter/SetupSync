import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:setupsync/core/constants.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:line_icons/line_icons.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/neon_button.dart';
import '../services/persona_service.dart';
import '../models/software_item.dart';
import '../services/native_bridge.dart';
import '../services/settings_service.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import '../utils/ui_utils.dart';

class SoftwareHubPage extends ConsumerStatefulWidget {
  const SoftwareHubPage({super.key});

  @override
  ConsumerState<SoftwareHubPage> createState() => _SoftwareHubPageState();
}

class _SoftwareHubPageState extends ConsumerState<SoftwareHubPage> {
  List<SoftwareItem> _items = [];
  bool _loading = true;
  Map<String, String> _versions = {};
  Map<String, dynamic> _releases = {};
  Map<String, double> _downloadProgress = {};
  Map<String, bool> _isDownloading = {};
  Map<String, String> _localPaths = {};
  Map<String, bool> _installedMap = {};
  Set<SoftwareItem> _selectedItems = {};
  bool _isBatchProcessing = false;
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _loadSources();
  }

  void _checkAccess() {
  }

  Future<void> _loadSources() async {
    final persona = ref.read(personaProvider);
    final customSources = SettingsService.getCustomSources();
    final customItems = customSources
        .map((s) => SoftwareItem.fromJson(jsonDecode(s)))
        .toList();
    
    final allItems = [...SoftwareItem.catalog, ...customItems];
    final filteredItems = (persona == AppPersona.basic)
        ? allItems.where((item) => item.type == 'playstore').toList()
        : allItems;

    if (mounted) {
      setState(() {
        _items = filteredItems;
        _loading = false;
      });
      _fetchVersions();
    }
  }

  void _addCustomSource() {
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();

    showGlassDialog(
      context: context,
      title: 'Add Custom Source',
      content: StatefulBuilder(
        builder: (context, setState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Software Name',
                  hintText: 'e.g. My App',
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: InputDecoration(
                  labelText: 'GitHub Repo URL',
                  hintText: 'https://github.com/owner/repo',
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
        ),
        TextButton(
          onPressed: () async {
            if (nameCtrl.text.isNotEmpty &&
                urlCtrl.text.contains('github.com')) {
              final newItem = SoftwareItem(
                name: nameCtrl.text,
                type: 'github',
                description: 'Custom repository source.',
                url: urlCtrl.text,
              );
              await SettingsService.addCustomSource(
                jsonEncode(newItem.toJson()),
              );
              Navigator.pop(context);
              _loadSources();
            }
          },
          child: const Text('ADD', style: TextStyle(color: AppTheme.cyanNeon)),
        ),
      ],
    );
  }

  Future<void> _fetchVersions() async {
    final dio = Dio();
    final saveDirPath = AppConstants.downloadPath;
    final directory = Directory(saveDirPath);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    for (var item in _items) {
      if (item.type == 'github' && item.url != null) {
        try {
          final uri = Uri.parse(item.url!);
          final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
          if (segments.length >= 2) {
            final owner = segments[0];
            final repo = segments[1];
            final res = await dio.get(
              'https://api.github.com/repos/$owner/$repo/releases/latest',
            );
            if (res.statusCode == 200 && mounted) {
              final v = res.data['tag_name'];
              final localFile = File(
                '$saveDirPath/${item.name.replaceAll(' ', '_')}_$v.apk',
              );
              final isLocal = await localFile.exists();

              setState(() {
                _versions[item.name] = v;
                _releases[item.name] = res.data;
                if (isLocal) _localPaths[item.name] = localFile.path;
              });
            }
          }
        } catch (e) {
             if (mounted) {
               setState(() {
                 _versions[item.name] = 'Error';
               });
             }
        }
      } else if (item.type == 'playstore' && mounted) {
        final installed = await NativeBridge.isAppInstalled(item.package!);
        setState(() {
          _versions[item.name] = 'Playstore';
          _installedMap[item.name] = installed;
        });
      }
    }
  }

  Future<String?> _resolveApkUrl(List<dynamic> assets) async {
    final apks = assets
        .where((a) => a['name'].toString().toLowerCase().endsWith('.apk'))
        .toList();
    if (apks.isEmpty) return null;
    if (apks.length == 1) return apks.first['browser_download_url'];

    final androidInfo = await DeviceInfoPlugin().androidInfo;
    final abis = androidInfo.supportedAbis;

    for (String abi in abis) {
      final lowerAbi = abi.toLowerCase();
      for (var apk in apks) {
        final name = apk['name'].toString().toLowerCase();
        if (name.contains(lowerAbi)) return apk['browser_download_url'];
        if (lowerAbi.contains('arm64') &&
            (name.contains('arm64') ||
                name.contains('v8a') ||
                name.contains('aarch64'))) {
          return apk['browser_download_url'];
        }
        if (lowerAbi.contains('armeabi-v7') &&
            (name.contains('armv7') ||
                name.contains('v7a') ||
                name.contains('armeabi'))) {
          return apk['browser_download_url'];
        }
        if (lowerAbi.contains('x86_64') && name.contains('x86_64')) {
          return apk['browser_download_url'];
        }
      }
    }

    for (var apk in apks) {
      final name = apk['name'].toString().toLowerCase();
      if (name.contains('universal')) return apk['browser_download_url'];
    }

    return apks.first['browser_download_url'];
  }

  Future<void> _handleGetAction(SoftwareItem item) async {
    if (item.type == 'playstore' && item.package != null) {
      final installed = await NativeBridge.isAppInstalled(item.package!);
      if (installed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} is already installed.')),
        );
        return;
      }
      final intentUri = Uri.parse('market://details?id=${item.package}');
      if (await canLaunchUrl(intentUri)) {
        await launchUrl(intentUri);
      } else {
        await launchUrl(
          Uri.parse(
            'https://play.google.com/store/apps/details?id=${item.package}',
          ),
        );
      }
      return;
    }

    if (item.type == 'github') {
      if (_localPaths.containsKey(item.name)) {
        await OpenFilex.open(_localPaths[item.name]!);
        return;
      }

      final release = _releases[item.name];
      if (release == null) return;

      final assets = release['assets'] as List<dynamic>?;
      if (assets == null || assets.isEmpty) return;

      final url = await _resolveApkUrl(assets);
      if (url == null) return;

      await Permission.storage.request();
      if (!mounted) return;

      setState(() {
        _isDownloading[item.name] = true;
        _downloadProgress[item.name] = 0.0;
      });

      try {
        final dir =
            await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory();
        final saveDirPath = '${dir.path}/SoftwareHub';
        final version = _versions[item.name] ?? 'v1';
        final savePath =
            '$saveDirPath/${item.name.replaceAll(' ', '_')}_$version.apk';
        final dio = Dio();

        await dio.download(
          url,
          savePath,
          onReceiveProgress: (count, total) {
            if (total != -1 && mounted) {
              final double prog = count / total;
              NativeBridge.showNotification(
                'Downloading',
                '${item.name} - ${(prog * 100).toInt()}%',
              );

              setState(() {
                _downloadProgress[item.name] = prog;
              });
            }
          },
        );

        if (mounted) {
          NativeBridge.showNotification('Download Complete', item.name);
          setState(() {
            _isDownloading[item.name] = false;
            _localPaths[item.name] = savePath;
          });
        }

        await OpenFilex.open(savePath);
      } catch (e) {
        if (mounted) {
          NativeBridge.showNotification('Download Failed', item.name);
          setState(() {
            _isDownloading[item.name] = false;
          });
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(
            content: Text(UIUtils.formatError(e)),
            backgroundColor: AppTheme.alertRed,
          ));
        }
      }
    }
  }

  Future<void> _processSelected() async {
    if (_selectedItems.isEmpty) return;

    setState(() => _isBatchProcessing = true);
    final selected = _selectedItems.toList();
    setState(() => _selectedItems.clear());

    final playstoreApps = selected.where((t) => t.type == 'playstore').toList();
    if (playstoreApps.isNotEmpty && mounted) {
      await showGlassDialog(
        context: context,
        title: 'Play Store Automation',
        content: Text(
          'You are about to sequentially install ${playstoreApps.length} Play Store app(s). Please ensure you are logged into Google Play. We will open each app page; tap Install, then return to SetupSync to continue to the next.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: AppTheme.cyanNeon)),
          ),
        ],
      );
    }

    for (var tool in selected) {
      if (tool.type == 'playstore') {
        final already = await NativeBridge.isAppInstalled(tool.package!);
        if (already) continue;

        await _handleGetAction(tool);
        NativeBridge.showNotification(
          'Action Required',
          'Please install ${tool.name} in Play Store then return.',
        );

        bool installed = false;
        int attempts = 0;
        while (!installed && mounted && attempts < 40) {
          await Future.delayed(const Duration(seconds: 3));
          installed = await NativeBridge.isAppInstalled(tool.package!);
          attempts++;
        }
        if (installed && mounted) {
          setState(() => _installedMap[tool.name] = true);
        }
      } else {
        await _handleGetAction(tool);
        await Future.delayed(const Duration(seconds: 2));
      }
    }

    if (mounted) {
      setState(() => _isBatchProcessing = false);
      NativeBridge.showNotification(
        'Batch Complete',
        'All selected software processed.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch Processing Complete')),
      );
    }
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

    final persona = ref.watch(personaProvider);
    final isBasic = persona == AppPersona.basic;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Software Hub'),
        actions: [
          if (!isBasic)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add Custom Source',
              onPressed: _addCustomSource,
            ),
          IconButton(
            icon: Icon(_isSelectionMode ? Icons.close : Icons.checklist),
            tooltip: 'Selection Mode',
            onPressed: () {
              setState(() {
                _isSelectionMode = !_isSelectionMode;
                if (!_isSelectionMode) _selectedItems.clear();
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GlassCard(
              opacity: 0.1,
              child: Text(
                'Browse and synchronize high-performance tools directly to your system.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 30),
            if (_isBatchProcessing)
              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: AppTheme.cyanNeon),
                      SizedBox(height: 8),
                      Text(
                        'Batch Processing...',
                        style: TextStyle(
                          color: AppTheme.cyanNeon,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!isBasic) ...[
              const Text(
                'GITHUB RELEASES',
                style: TextStyle(
                  letterSpacing: 2,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ..._items
                  .where((t) => t.type == 'github')
                  .map((tool) => _buildSoftwareRow(tool)),
              const SizedBox(height: 30),
            ],
            const Text(
              'PLAY STORE APPS',
              style: TextStyle(
                letterSpacing: 2,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ..._items
                .where((t) => t.type == 'playstore')
                .map((tool) => _buildSoftwareRow(tool)),
          ],
        ),
      ),
      floatingActionButton: _selectedItems.isNotEmpty && !_isBatchProcessing
          ? FloatingActionButton.extended(
              onPressed: _processSelected,
              backgroundColor: AppTheme.cyanNeon,
              icon: const Icon(Icons.download, color: Colors.black),
              label: Text(
                'PROCESS (${_selectedItems.length})',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildSoftwareRow(SoftwareItem tool) {
    final isDownloading = _isDownloading[tool.name] ?? false;
    final progress = _downloadProgress[tool.name] ?? 0.0;
    final version = _versions[tool.name] ?? 'Checking...';

    String btnLabel = 'GET';
    if (version == 'Checking...') {
      btnLabel = '...';
    } else if (tool.type == 'github' && _localPaths.containsKey(tool.name)) {
      btnLabel = 'INSTALL';
    } else if (tool.type == 'playstore' && (_installedMap[tool.name] == true)) {
      btnLabel = '✔️';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ).copyWith(right: 5),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.cyanNeon.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                tool.type == 'github' ? LineIcons.github : LineIcons.googlePlay,
                color: AppTheme.cyanNeon,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tool.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        "${tool.type.toUpperCase()} ${version != 'Checking...' && version != 'Playstore' && version != 'Error' ? '($version)' : ''}",
                        style: TextStyle(
                          fontSize: 10,
                          color: version == 'Error' ? AppTheme.alertRed : AppTheme.cyanNeon.withValues(alpha: 0.7),
                        ),
                      ),
                      if (version == 'Error')
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.only(left: 8),
                          icon: const Icon(Icons.refresh, size: 14, color: AppTheme.alertRed),
                          onPressed: () => _fetchVersions(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tool.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  if (isDownloading) ...[
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.white10,
                        valueColor: const AlwaysStoppedAnimation(
                          AppTheme.cyanNeon,
                        ),
                        minHeight: 4,
                      ),
                    ),
                  ],
                  if (isDownloading)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        '${(progress * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: AppTheme.cyanNeon,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              children: [
                if (_isSelectionMode)
                  Checkbox(
                    value: _selectedItems.contains(tool),
                    activeColor: AppTheme.cyanNeon,
                    checkColor: Colors.black,
                    onChanged:
                        _isDownloading[tool.name] == true || btnLabel == 'OPEN'
                        ? null
                        : (val) {
                            setState(() {
                              if (val == true) {
                                _selectedItems.add(tool);
                              } else {
                                _selectedItems.remove(tool);
                              }
                            });
                          },
                  ),
                if (!_isSelectionMode && !isDownloading)
                  NeonButton(
                    label: btnLabel,
                    onPressed: version == 'Checking...'
                        ? () {}
                        : () => _handleGetAction(tool),
                    fullWidth: false,
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

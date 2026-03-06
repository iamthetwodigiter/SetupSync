import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/data_models.dart';
import '../core/theme.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/neon_button.dart';
import '../services/native_bridge.dart';
import '../services/activity_service.dart';
import 'progress_page.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/log_service.dart';
import '../services/backup_service.dart';

enum DataType { sms, callLog, contact }

class DataSelectionPage extends StatefulWidget {
  final DataType type;
  const DataSelectionPage({super.key, required this.type});

  @override
  State<DataSelectionPage> createState() => _DataSelectionPageState();
}

class _DataSelectionPageState extends State<DataSelectionPage> {
  List<dynamic> _items = [];
  bool _loading = true;
  String _title = '';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    String raw = '';
    switch (widget.type) {
      case DataType.sms:
        _title = 'SMS Backups';
        await Permission.sms.request();
        raw = await NativeBridge.backupSMS();
        _items = (jsonDecode(raw) as List).map((i) => SmsItem.fromJson(i)).toList();
        break;
      case DataType.callLog:
        _title = 'Call Log Backups';
        await Permission.phone.request();
        raw = await NativeBridge.backupCallLogs();
        _items = (jsonDecode(raw) as List).map((i) => CallLogItem.fromJson(i)).toList();
        break;
      case DataType.contact:
        _title = 'Contact Backups';
        await Permission.contacts.request();
        raw = await NativeBridge.backupContacts();
        _items = (jsonDecode(raw) as List).map((i) => ContactItem.fromJson(i)).toList();
        break;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _runBackup() {
    final selectedItems = _items.where((i) => i.selected).toList();
    if (selectedItems.isEmpty) return;

    final sessionId = 'backup_${DateTime.now().millisecondsSinceEpoch}';
    final progressController = StreamController<ProgressUpdate>();
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressPage(
          title: 'Exporting $_title',
          progressStream: progressController.stream,
          sessionId: sessionId,
        ),
      ),
    );

    Future.microtask(() async {
      final container = ProviderScope.containerOf(context, listen: false);
      final logNotifier = container.read(sessionLogsProvider(sessionId).notifier);
      
      try {
        await Permission.storage.request();
        await Permission.manageExternalStorage.request();
        
        LogService.startSession(sessionId);
        logNotifier.add('Starting data backup for $_title', level: 'INFO');
        logNotifier.add('Preparing to backup ${selectedItems.length} records...', level: 'DEBUG');

        progressController.add(ProgressUpdate(
          currentItem: 'BACKING UP SELECTED DATA...',
          currentProgress: 0.5,
          overallProgress: 0.2,
        ));

        logNotifier.add('Serializing data to JSON format...', level: 'DEBUG');
        final jsonExport = jsonEncode(selectedItems.map((e) => e.toJson()).toList());
        final categoryMap = {
          DataType.sms: 'SMS',
          DataType.callLog: 'Calls',
          DataType.contact: 'Contacts',
        };
        final category = categoryMap[widget.type]!;

        logNotifier.add('Writing backup to local storage...', level: 'INFO');
        final record = await BackupService.saveBackup(
          category: category,
          content: jsonExport,
          recordCount: selectedItems.length,
        );

        if (record != null) {
          logNotifier.add('Archive successfully written to ${record.filePath}', level: 'INFO');
          await container.read(activityProvider.notifier).log(
            'Data Backup', 
            'Saved $category (${record.recordCount} items) to storage',
            sessionId: sessionId,
          );
          
          await NativeBridge.showNotification('Data Synced', 'System data successfully written to storage.');
        } else {
          throw Exception('STORAGE_WRITE_FAILURE');
        }

        progressController.add(ProgressUpdate(
          currentItem: 'SYNCHRONIZATION COMPLETE',
          currentProgress: 1.0,
          overallProgress: 1.0,
          isDone: true,
        ));
      } catch (e) {
        logNotifier.add('CRITICAL FAILURE: ${e.toString()}', level: 'ERROR');
        progressController.add(ProgressUpdate(
          currentItem: 'ERROR',
          currentProgress: 0.0,
          overallProgress: 0.0,
          isDone: true,
          error: e.toString(),
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              icon: Icon(
                _items.every((i) => i.selected)
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
              ),
              onPressed: () {
                setState(() {
                  final allSelected = _items.every((i) => i.selected);
                  for (var item in _items) {
                    item.selected = !allSelected;
                  }
                });
              },
              tooltip: 'Select/Deselect All',
            ),
        ],
      ),

      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.cyanNeon))
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_off, size: 64, color: Colors.white10),
                      const SizedBox(height: 16),
                      Text(
                        'No ${widget.type.name.toUpperCase()} system data found.',
                        style: TextStyle(color: Colors.white38),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          String title = '';
                          String sub = '';
                          if (item is SmsItem) {
                            title = item.address;
                            sub = item.body;
                          } else if (item is CallLogItem) {
                            title = item.name.isEmpty ? item.number : item.name;
                            sub = item.number;
                          } else if (item is ContactItem) {
                            title = item.name;
                            sub = item.number;
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(horizontal: 12).copyWith(right: 0),
                              child: CheckboxListTile(
                                value: item.selected,
                                onChanged: (v) => setState(() => item.selected = v!),
                                title: Text(title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                subtitle: Text(sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: Colors.white54)),
                                activeColor: AppTheme.cyanNeon,
                                checkColor: Colors.black,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: NeonButton(
                        label: 'BACKUP SELECTED',
                        onPressed: _items.any((i) => i.selected) ? _runBackup : null,
                      ),
                    ),
                  ],
                ),
    );
  }
}

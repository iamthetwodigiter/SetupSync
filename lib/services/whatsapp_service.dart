import '../services/root_service.dart';
import '../services/task_manager.dart';
import '../models/task_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WhatsAppService {
  final Ref _ref;

  WhatsAppService(this._ref);

  Future<void> runBackupWorkflow() async {
    final manager = _ref.read(taskManagerProvider);
    final id = 'wa_${DateTime.now().millisecondsSinceEpoch}';

    manager.addTask(SyncTask(
      id: id,
      name: 'WhatsApp Media Sync',
      category: 'Utilities',
      status: TaskStatus.running,
      progress: 0.1,
    ));

    try {
      // Step 1: Check Connection
      manager.updateTask(id, progress: 0.2);
      await Future.delayed(const Duration(seconds: 1));

      // Step 2: Toggle Connectivity (Root)
      manager.updateTask(id, progress: 0.4);
      await RootService.execute('svc wifi disable', useRoot: true);
      await RootService.execute('svc data disable', useRoot: true);

      // Step 3: Archive (Simulated)
      manager.updateTask(id, progress: 0.7);
      await Future.delayed(const Duration(seconds: 2));

      // Step 4: Restore Connectivity
      manager.updateTask(id, progress: 0.9);
      await RootService.execute('svc wifi enable', useRoot: true);
      await RootService.execute('svc data enable', useRoot: true);

      manager.updateTask(id, status: TaskStatus.completed, progress: 1.0);
    } catch (e) {
      manager.updateTask(id, status: TaskStatus.failed, error: e.toString());
    }
  }
}

final whatsappServiceProvider = Provider((ref) => WhatsAppService(ref));

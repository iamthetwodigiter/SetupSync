import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_model.dart';

final taskListProvider = StateProvider<List<SyncTask>>((ref) => []);

class TaskManager {
  final Ref _ref;

  TaskManager(this._ref);

  void addTask(SyncTask task) {
    _ref.read(taskListProvider.notifier).update((state) => [...state, task]);
  }

  void updateTask(String id, {TaskStatus? status, double? progress, String? error}) {
    _ref.read(taskListProvider.notifier).update((state) {
      return state.map((task) {
        if (task.id == id) {
          return task.copyWith(
            status: status,
            progress: progress,
            error: error,
          );
        }
        return task;
      }).toList();
    });
  }

  void removeTask(String id) {
    _ref.read(taskListProvider.notifier).update((state) => state.where((t) => t.id != id).toList());
  }

  void clearCompleted() {
    _ref.read(taskListProvider.notifier).update((state) => state.where((t) => t.status != TaskStatus.completed).toList());
  }
}

final taskManagerProvider = Provider((ref) => TaskManager(ref));

final runningTasksProvider = Provider((ref) {
  return ref.watch(taskListProvider).where((t) => t.status == TaskStatus.running).toList();
});

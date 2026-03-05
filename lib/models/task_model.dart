enum TaskStatus { pending, running, completed, failed }

class SyncTask {
  final String id;
  final String name;
  final String category;
  final TaskStatus status;
  final double progress;
  final String? error;
  final DateTime timestamp;

  SyncTask({
    required this.id,
    required this.name,
    required this.category,
    this.status = TaskStatus.pending,
    this.progress = 0.0,
    this.error,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  SyncTask copyWith({
    TaskStatus? status,
    double? progress,
    String? error,
  }) {
    return SyncTask(
      id: id,
      name: name,
      category: category,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      error: error ?? this.error,
      timestamp: timestamp,
    );
  }
}

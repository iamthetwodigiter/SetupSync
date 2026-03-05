class BackupRecord {
  final String id;
  final String category;
  final String fileName;
  final String filePath;
  final String timestamp;
  final int recordCount;
  final double sizeInKb;
  final String? label;

  BackupRecord({
    required this.id,
    required this.category,
    required this.fileName,
    required this.filePath,
    required this.timestamp,
    required this.recordCount,
    required this.sizeInKb,
    this.label,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'category': category,
    'fileName': fileName,
    'filePath': filePath,
    'timestamp': timestamp,
    'recordCount': recordCount,
    'sizeInKb': sizeInKb,
    'label': label,
  };

  factory BackupRecord.fromMap(Map<dynamic, dynamic> map) => BackupRecord(
    id: map['id'] ?? '',
    category: map['category'] ?? '',
    fileName: map['fileName'] ?? '',
    filePath: map['filePath'] ?? '',
    timestamp: map['timestamp'] ?? '',
    recordCount: map['recordCount'] ?? 0,
    sizeInKb: (map['sizeInKb'] ?? 0.0).toDouble(),
    label: map['label'],
  );
}

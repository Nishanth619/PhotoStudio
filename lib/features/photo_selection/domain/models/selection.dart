class Selection {
  final String id;
  final String projectId;
  final String photoId;
  final bool isImportant;
  final DateTime selectedAt;

  const Selection({
    required this.id,
    required this.projectId,
    required this.photoId,
    required this.isImportant,
    required this.selectedAt,
  });

  factory Selection.fromMap(Map<String, dynamic> m) => Selection(
    id:          m['id'] as String,
    projectId:   m['project_id'] as String,
    photoId:     m['photo_id'] as String,
    isImportant: (m['is_important'] as bool?) ?? false,
    selectedAt:  DateTime.parse(m['selected_at'] as String),
  );
}

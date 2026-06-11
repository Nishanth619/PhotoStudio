class Folder {
  final String id;
  final String projectId;
  final String name;
  final int sortOrder;
  final DateTime createdAt;

  const Folder({
    required this.id,
    required this.projectId,
    required this.name,
    required this.sortOrder,
    required this.createdAt,
  });

  factory Folder.fromMap(Map<String, dynamic> m) => Folder(
    id:        m['id'] as String,
    projectId: m['project_id'] as String,
    name:      m['name'] as String,
    sortOrder: (m['sort_order'] as int?) ?? 0,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'project_id': projectId,
    'name':       name,
    'sort_order': sortOrder,
  };
}

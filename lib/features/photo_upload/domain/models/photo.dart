class Photo {
  final String id;
  final String projectId;
  final String? folderId;
  final String originalUrl;
  final String previewUrl;
  final String thumbnailUrl;
  final String filename;
  final int? fileSizeBytes;
  final bool isSelected;
  final bool isImportant;
  final int sortOrder;
  final DateTime uploadedAt;

  const Photo({
    required this.id,
    required this.projectId,
    this.folderId,
    required this.originalUrl,
    required this.previewUrl,
    required this.thumbnailUrl,
    required this.filename,
    this.fileSizeBytes,
    required this.isSelected,
    required this.isImportant,
    required this.sortOrder,
    required this.uploadedAt,
  });

  factory Photo.fromMap(Map<String, dynamic> m) => Photo(
    id:            m['id'] as String,
    projectId:     m['project_id'] as String,
    folderId:      m['folder_id'] as String?,
    originalUrl:   m['original_url'] as String,
    previewUrl:    m['preview_url'] as String,
    thumbnailUrl:  m['thumbnail_url'] as String,
    filename:      m['filename'] as String,
    fileSizeBytes: m['file_size_bytes'] as int?,
    isSelected:    (m['is_selected'] as bool?) ?? false,
    isImportant:   (m['is_important'] as bool?) ?? false,
    sortOrder:     (m['sort_order'] as int?) ?? 0,
    uploadedAt:    DateTime.parse(m['uploaded_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'project_id':    projectId,
    'folder_id':     folderId,
    'original_url':  originalUrl,
    'preview_url':   previewUrl,
    'thumbnail_url': thumbnailUrl,
    'filename':      filename,
    'file_size_bytes': fileSizeBytes,
    'sort_order':    sortOrder,
  };

  Photo copyWith({
    bool? isSelected, bool? isImportant, String? folderId, int? sortOrder,
  }) => Photo(
    id: id, projectId: projectId, originalUrl: originalUrl,
    previewUrl: previewUrl, thumbnailUrl: thumbnailUrl, filename: filename,
    fileSizeBytes: fileSizeBytes, uploadedAt: uploadedAt,
    folderId:    folderId    ?? this.folderId,
    isSelected:  isSelected  ?? this.isSelected,
    isImportant: isImportant ?? this.isImportant,
    sortOrder:   sortOrder   ?? this.sortOrder,
  );
}

class UploadTask {
  final String localPath;
  final String filename;
  final String photoId;
  UploadStatus status;
  double progress;
  String? error;

  UploadTask({
    required this.localPath,
    required this.filename,
    required this.photoId,
    this.status = UploadStatus.pending,
    this.progress = 0,
    this.error,
  });
}

enum UploadStatus { pending, uploading, done, failed }

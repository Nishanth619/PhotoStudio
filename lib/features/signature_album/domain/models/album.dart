class Album {
  final String id;
  final String projectId;
  final String photographerId;
  final String title;
  final String? musicUrl;
  final bool isDownloadEnabled;
  final bool isPasswordProtected;
  final String? password;
  final int slideshowIntervalSec;
  final DateTime createdAt;

  const Album({
    required this.id,
    required this.projectId,
    required this.photographerId,
    required this.title,
    this.musicUrl,
    required this.isDownloadEnabled,
    required this.isPasswordProtected,
    this.password,
    required this.slideshowIntervalSec,
    required this.createdAt,
  });

  factory Album.fromMap(Map<String, dynamic> m) => Album(
    id:                  m['id'] as String,
    projectId:           m['project_id'] as String,
    photographerId:      m['photographer_id'] as String,
    title:               m['title'] as String,
    musicUrl:            m['music_url'] as String?,
    isDownloadEnabled:   (m['is_download_enabled'] as bool?) ?? false,
    isPasswordProtected: (m['is_password_protected'] as bool?) ?? false,
    password:            m['password'] as String?,
    slideshowIntervalSec: (m['slideshow_interval_sec'] as int?) ?? 3,
    createdAt:           DateTime.parse(m['created_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'project_id':            projectId,
    'photographer_id':       photographerId,
    'title':                 title,
    'music_url':             musicUrl,
    'is_download_enabled':   isDownloadEnabled,
    'is_password_protected': isPasswordProtected,
    'password':              password,
    'slideshow_interval_sec': slideshowIntervalSec,
  };
}

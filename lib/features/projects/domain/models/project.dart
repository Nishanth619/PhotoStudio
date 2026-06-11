enum ProjectStatus { active, shared, completed, archived }

extension ProjectStatusX on ProjectStatus {
  String get label {
    switch (this) {
      case ProjectStatus.active:    return 'Active';
      case ProjectStatus.shared:    return 'Shared';
      case ProjectStatus.completed: return 'Completed';
      case ProjectStatus.archived:  return 'Archived';
    }
  }

  static ProjectStatus fromString(String s) {
    switch (s) {
      case 'shared':    return ProjectStatus.shared;
      case 'completed': return ProjectStatus.completed;
      case 'archived':  return ProjectStatus.archived;
      default:          return ProjectStatus.active;
    }
  }
}

class Project {
  final String id;
  final String photographerId;
  final String name;
  final DateTime? shootDate;
  final ProjectStatus status;
  final String? shareLink;
  final String? sharePin;
  final DateTime? shareExpiresAt;
  final String? clientName;
  final String? clientPhone;
  final String? clientEmail;
  final int selectionLimit;
  final bool isDownloadDisabled;
  final bool isBlocked;
  final int photoCount;
  final int selectedCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Project({
    required this.id,
    required this.photographerId,
    required this.name,
    this.shootDate,
    required this.status,
    this.shareLink,
    this.sharePin,
    this.shareExpiresAt,
    this.clientName,
    this.clientPhone,
    this.clientEmail,
    required this.selectionLimit,
    required this.isDownloadDisabled,
    required this.isBlocked,
    required this.photoCount,
    required this.selectedCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Project.fromMap(Map<String, dynamic> m) => Project(
    id:                 m['id'] as String,
    photographerId:     m['photographer_id'] as String,
    name:               m['name'] as String,
    shootDate:          m['shoot_date'] != null ? DateTime.parse(m['shoot_date']) : null,
    status:             ProjectStatusX.fromString(m['status'] as String),
    shareLink:          m['share_link'] as String?,
    sharePin:           m['share_pin'] as String?,
    shareExpiresAt:     m['share_expires_at'] != null ? DateTime.parse(m['share_expires_at']) : null,
    clientName:         m['client_name'] as String?,
    clientPhone:        m['client_phone'] as String?,
    clientEmail:        m['client_email'] as String?,
    selectionLimit:     (m['selection_limit'] as int?) ?? 0,
    isDownloadDisabled: (m['is_download_disabled'] as bool?) ?? false,
    isBlocked:          (m['is_blocked'] as bool?) ?? false,
    photoCount:         (m['photo_count'] as int?) ?? 0,
    selectedCount:      (m['selected_count'] as int?) ?? 0,
    createdAt:          DateTime.parse(m['created_at'] as String),
    updatedAt:          DateTime.parse(m['updated_at'] as String),
  );

  Map<String, dynamic> toInsertMap() => {
    'photographer_id':     photographerId,
    'name':                name,
    'shoot_date':          shootDate?.toIso8601String().split('T').first,
    'status':              status.name,
    'client_name':         clientName,
    'client_phone':        clientPhone,
    'client_email':        clientEmail,
    'selection_limit':     selectionLimit,
    'is_download_disabled': isDownloadDisabled,
    'is_blocked':          isBlocked,
  };

  Project copyWith({
    String? name, DateTime? shootDate, ProjectStatus? status,
    String? shareLink, String? sharePin, DateTime? shareExpiresAt,
    String? clientName, String? clientPhone, String? clientEmail,
    int? selectionLimit, bool? isDownloadDisabled, bool? isBlocked,
    int? photoCount, int? selectedCount,
  }) => Project(
    id: id, photographerId: photographerId,
    name:               name               ?? this.name,
    shootDate:          shootDate          ?? this.shootDate,
    status:             status             ?? this.status,
    shareLink:          shareLink          ?? this.shareLink,
    sharePin:           sharePin           ?? this.sharePin,
    shareExpiresAt:     shareExpiresAt     ?? this.shareExpiresAt,
    clientName:         clientName         ?? this.clientName,
    clientPhone:        clientPhone        ?? this.clientPhone,
    clientEmail:        clientEmail        ?? this.clientEmail,
    selectionLimit:     selectionLimit     ?? this.selectionLimit,
    isDownloadDisabled: isDownloadDisabled ?? this.isDownloadDisabled,
    isBlocked:          isBlocked          ?? this.isBlocked,
    photoCount:         photoCount         ?? this.photoCount,
    selectedCount:      selectedCount      ?? this.selectedCount,
    createdAt: createdAt, updatedAt: updatedAt,
  );

  bool get isShared => shareLink != null;
  bool get hasSelectionLimit => selectionLimit > 0;
  bool get isOverLimit => hasSelectionLimit && selectedCount > selectionLimit;
}

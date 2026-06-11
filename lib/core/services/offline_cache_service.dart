import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../constants/app_constants.dart';
import '../../features/projects/domain/models/project.dart';
import '../../features/photo_upload/domain/models/photo.dart';

/// Hive-backed offline cache for projects and photos.
/// Used to show stale data when the device is offline.
class OfflineCacheService {
  OfflineCacheService._();

  // ── Projects ─────────────────────────────────────────────
  static Future<void> saveProjects(List<Project> projects) async {
    final box = await Hive.openBox<String>(AppConstants.projectsBox);
    await box.clear();
    for (final p in projects) {
      await box.put(p.id, jsonEncode(p.toInsertMap()..['id'] = p.id
        ..['status'] = p.status.name
        ..['photo_count'] = p.photoCount
        ..['selected_count'] = p.selectedCount
        ..['created_at'] = p.createdAt.toIso8601String()
        ..['updated_at'] = p.updatedAt.toIso8601String()
      ));
    }
  }

  static Future<List<Project>> loadProjects() async {
    try {
      final box = await Hive.openBox<String>(AppConstants.projectsBox);
      return box.values
          .map((json) => Project.fromMap(jsonDecode(json) as Map<String, dynamic>))
          .toList();
    } catch (_) { return []; }
  }

  // ── Photos ────────────────────────────────────────────────
  static Future<void> savePhotos(String projectId, List<Photo> photos) async {
    final box = await Hive.openBox<String>(AppConstants.photosBox);
    // Use key = "projectId:photoId"
    for (final photo in photos) {
      await box.put('$projectId:${photo.id}', jsonEncode({
        'id': photo.id, 'project_id': photo.projectId,
        'folder_id': photo.folderId,
        'original_url': photo.originalUrl, 'preview_url': photo.previewUrl,
        'thumbnail_url': photo.thumbnailUrl, 'filename': photo.filename,
        'file_size_bytes': photo.fileSizeBytes,
        'is_selected': photo.isSelected, 'is_important': photo.isImportant,
        'sort_order': photo.sortOrder,
        'uploaded_at': photo.uploadedAt.toIso8601String(),
      }));
    }
  }

  static Future<List<Photo>> loadPhotos(String projectId) async {
    try {
      final box = await Hive.openBox<String>(AppConstants.photosBox);
      final prefix = '$projectId:';
      return box.keys
          .where((k) => k.toString().startsWith(prefix))
          .map((k) => Photo.fromMap(jsonDecode(box.get(k)!) as Map<String, dynamic>))
          .toList();
    } catch (_) { return []; }
  }

  static Future<void> clearAll() async {
    await Hive.deleteBoxFromDisk(AppConstants.projectsBox);
    await Hive.deleteBoxFromDisk(AppConstants.photosBox);
  }
}

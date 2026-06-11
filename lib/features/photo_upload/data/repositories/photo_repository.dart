import 'dart:io';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/models/photo.dart';

class PhotoRepository {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  Future<List<Photo>> getPhotos(String projectId) async {
    try {
      final data = await _client
          .from(AppConstants.photosTable)
          .select()
          .eq('project_id', projectId)
          .order('sort_order')
          .order('uploaded_at');
      return (data as List).map((m) => Photo.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load photos: $e');
    }
  }

  /// Fetches a single [pageSize]-photo chunk starting at [offset].
  /// Used by the client gallery infinite-scroll pagination.
  /// Returns an empty list when there are no more photos.
  Future<List<Photo>> getPhotosPage(
    String projectId, {
    required int offset,
    required int pageSize,
  }) async {
    try {
      final data = await _client
          .from(AppConstants.photosTable)
          .select()
          .eq('project_id', projectId)
          .order('sort_order')
          .order('uploaded_at')
          .range(offset, offset + pageSize - 1);
      return (data as List).map((m) => Photo.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load photos page: $e');
    }
  }

  Future<List<Photo>> getPhotosByFolder(String projectId, String folderId) async {
    try {
      final data = await _client
          .from(AppConstants.photosTable)
          .select()
          .eq('project_id', projectId)
          .eq('folder_id', folderId)
          .order('sort_order');
      return (data as List).map((m) => Photo.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load photos: $e');
    }
  }

  Future<Photo> uploadPhoto({
    required File file,
    required String projectId,
    required String? folderId,
    required int sortOrder,
    void Function(double)? onProgress,
  }) async {
    final photographerId = SupabaseService.currentUserId;
    if (photographerId == null) throw UploadException('User is not authenticated');
    final photoId = _uuid.v4();
    final filename = file.path.split('/').last;

    try {
      final urls = await StorageService.uploadPhoto(
        file: file,
        photographerId: photographerId,
        projectId: projectId,
        photoId: photoId,
        onProgress: onProgress,
      );

      final stat = await file.stat();
      final photoData = {
        'id':            photoId,
        'project_id':    projectId,
        'folder_id':     folderId,
        'original_url':  urls['original_url'],
        'preview_url':   urls['preview_url'],
        'thumbnail_url': urls['thumbnail_url'],
        'filename':      filename,
        'file_size_bytes': stat.size,
        'sort_order':    sortOrder,
      };

      final data = await _client
          .from(AppConstants.photosTable)
          .insert(photoData)
          .select()
          .single();
      return Photo.fromMap(data);
    } catch (e) {
      throw UploadException('Failed to upload $filename: $e');
    }
  }

  Future<void> deletePhotos(List<String> photoIds) async {
    try {
      // Get photo data first to delete storage files
      final data = await _client
          .from(AppConstants.photosTable)
          .select('id, project_id, original_url')
          .inFilter('id', photoIds);

      // Delete from DB
      await _client.from(AppConstants.photosTable).delete().inFilter('id', photoIds);

      // Delete from storage
      final photographerId = SupabaseService.currentUserId;
      if (photographerId == null) throw StorageException('User is not authenticated');
      for (final photo in data as List) {
        final pid = photo['id'] as String;
        final projId = photo['project_id'] as String;
        await StorageService.deletePhoto(
          photographerId: photographerId,
          projectId: projId,
          photoId: pid,
        );
      }
    } catch (e) {
      throw StorageException('Failed to delete photos: $e');
    }
  }

  Future<void> movePhotoToFolder(String photoId, String? folderId) async {
    await _client.from(AppConstants.photosTable)
        .update({'folder_id': folderId}).eq('id', photoId);
  }

  Future<void> reorderPhotos(List<String> orderedIds) async {
    final updates = orderedIds.asMap().entries.map((e) => {
      'id': e.value, 'sort_order': e.key,
    }).toList();
    for (final u in updates) {
      await _client.from(AppConstants.photosTable)
          .update({'sort_order': u['sort_order'] as int}).eq('id', u['id'] as String);
    }
  }

  Future<List<Photo>> getSelectedPhotos(String projectId) async {
    try {
      final data = await _client
          .from(AppConstants.photosTable)
          .select()
          .eq('project_id', projectId)
          .eq('is_selected', true)
          .order('sort_order');
      return (data as List).map((m) => Photo.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load selected photos: $e');
    }
  }
}

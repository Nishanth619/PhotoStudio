import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart' as app_exceptions;
import 'b2_storage_service.dart';
import 'supabase_service.dart';

/// Unified storage facade.
///
/// ┌──────────────────────────────────────────────────────────────────┐
/// │  Photos (originals, previews, thumbs) → Backblaze B2            │
/// │    Delivered via Cloudflare Worker CDN (stored as CF URLs in DB) │
/// │                                                                  │
/// │  Logos  → Supabase Storage bucket 'logos'  (small, low traffic) │
/// │  Music  → Supabase Storage bucket 'music'  (small, low traffic) │
/// └──────────────────────────────────────────────────────────────────┘
class StorageService {
  StorageService._();

  static final _storage = SupabaseService.client.storage;

  // ── Photos → Backblaze B2 ───────────────────────────────────────────────

  /// Upload all 3 photo variants (original, preview, thumbnail) to B2.
  /// Returns a map of Cloudflare CDN delivery URLs.
  static Future<Map<String, String>> uploadPhoto({
    required File file,
    required String photographerId,
    required String projectId,
    required String photoId,
    void Function(double progress)? onProgress,
  }) async {
    return B2StorageService.uploadPhoto(
      file:           file,
      photographerId: photographerId,
      projectId:      projectId,
      photoId:        photoId,
      onProgress:     onProgress,
    );
  }

  /// Delete a photo and all its variants from B2.
  static Future<void> deletePhoto({
    required String photographerId,
    required String projectId,
    required String photoId,
    String ext = 'jpg',
  }) async {
    await B2StorageService.deletePhoto(
      photographerId: photographerId,
      projectId:      projectId,
      photoId:        photoId,
      ext:            ext,
    );
  }

  /// Delete every file in a project folder from B2.
  static Future<void> deleteProjectFolder({
    required String photographerId,
    required String projectId,
  }) async {
    await B2StorageService.deleteProjectFolder(
      photographerId: photographerId,
      projectId:      projectId,
    );
  }

  // ── Logos → Supabase Storage ────────────────────────────────────────────

  /// Upload a photographer logo. Stays on Supabase Storage (small file).
  static Future<String> uploadLogo({
    required File file,
    required String photographerId,
  }) async {
    try {
      final ext      = path.extension(file.path).toLowerCase();
      final cleanExt = ext.replaceAll('.', '');
      final mimeType = 'image/${cleanExt == 'jpg' ? 'jpeg' : cleanExt}';
      final filePath = '$photographerId/logo$ext';

      await _storage.from(AppConstants.logosBucket).upload(
        filePath, file,
        fileOptions: FileOptions(upsert: true, contentType: mimeType),
      );
      return _getSupabasePublicUrl(AppConstants.logosBucket, filePath);
    } catch (e) {
      throw app_exceptions.StorageException('Failed to upload logo: $e');
    }
  }

  // ── Music → Supabase Storage ────────────────────────────────────────────

  /// Upload an album music file. Stays on Supabase Storage (low traffic).
  static Future<String> uploadMusic({
    required File file,
    required String photographerId,
    required String albumId,
  }) async {
    try {
      final ext      = path.extension(file.path).toLowerCase();
      final filePath = '$photographerId/$albumId/music$ext';

      await _storage.from(AppConstants.musicBucket).upload(
        filePath, file,
        fileOptions: const FileOptions(upsert: true, contentType: 'audio/mpeg'),
      );
      return _getSupabasePublicUrl(AppConstants.musicBucket, filePath);
    } catch (e) {
      throw app_exceptions.StorageException('Failed to upload music: $e');
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  static String _getSupabasePublicUrl(String bucket, String filePath) {
    return SupabaseService.client.storage.from(bucket).getPublicUrl(filePath);
  }
}
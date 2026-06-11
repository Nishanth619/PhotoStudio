import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:workmanager/workmanager.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path/path.dart' as p;
import 'supabase_service.dart';
import 'storage_service.dart';
import '../constants/app_constants.dart';

// ─── Task names ───────────────────────────────────────────
const _kUploadTask        = 'photo_upload_task';
const _kUploadQueueBox    = 'upload_queue';

/// Called by WorkManager in a separate isolate. Must be a top-level function.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != _kUploadTask) return Future.value(false);

    try {
      // Re-init dependencies inside the background isolate
      await dotenv.load(fileName: '.env');
      await Hive.initFlutter();
      
      // ✅ FIXED: Pass the required parameters from dotenv
      await SupabaseService.initialize(
        url: dotenv.env['SUPABASE_URL'] ?? '',
        anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
      );

      final box = await Hive.openBox<Map>(_kUploadQueueBox);
      final keys = box.keys.toList();

      for (final key in keys) {
        final item = Map<String, dynamic>.from(box.get(key) as Map);
        final filePath     = item['file_path']    as String;
        final projectId    = item['project_id']   as String;
        final photographerId = item['photographer_id'] as String;
        final photoId      = item['photo_id']      as String;

        final file = File(filePath);
        if (!await file.exists()) {
          await box.delete(key); // File gone — remove from queue
          continue;
        }

        try {
          final urls = await StorageService.uploadPhoto(
            file: file,
            photographerId: photographerId,
            projectId: projectId,
            photoId: photoId,
          );

          // Insert photo record into DB
          final filename = p.basename(filePath);
          final stat     = await file.stat();
          await SupabaseService.client.from(AppConstants.photosTable).insert({
            'id':               photoId,
            'project_id':       projectId,
            'original_url':    urls['original_url'],
            'preview_url':     urls['preview_url'],
            'thumbnail_url':   urls['thumbnail_url'],
            'filename':        filename,
            'file_size_bytes': stat.size,
            'sort_order':      item['sort_order'] ?? 0,
          });

          await box.delete(key); // Success — remove from queue
        } catch (_) {
          // Leave in queue — WorkManager will retry
        }
      }

      await Hive.close();
      return Future.value(true);
    } catch (_) {
      return Future.value(false);
    }
  });
}

/// Manages the persistent upload queue and WorkManager scheduling.
class BackgroundUploadService {
  BackgroundUploadService._();

  static Future<void> initialize() async {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  }

  /// Add a file to the persistent queue and schedule the worker.
  static Future<void> enqueue({
    required String filePath,
    required String projectId,
    required String photographerId,
    required String photoId,
    required int sortOrder,
  }) async {
    final box = await Hive.openBox<Map>(_kUploadQueueBox);
    await box.put(photoId, {
      'file_path':        filePath,
      'project_id':       projectId,
      'photographer_id': photographerId,
      'photo_id':         photoId,
      'sort_order':       sortOrder,
      'queued_at':        DateTime.now().toIso8601String(),
    });

    await Workmanager().registerOneOffTask(
      'upload_$photoId',
      _kUploadTask,
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: false,
      ),
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  /// Remove a specific item from the queue (e.g. after foreground upload succeeds).
  static Future<void> dequeue(String photoId) async {
    final box = await Hive.openBox<Map>(_kUploadQueueBox);
    await box.delete(photoId);
  }

  /// How many items are currently pending in the queue.
  static Future<int> pendingCount() async {
    final box = await Hive.openBox<Map>(_kUploadQueueBox);
    return box.length;
  }

  /// Clear everything (e.g. on sign-out).
  static Future<void> clearQueue() async {
    final box = await Hive.openBox<Map>(_kUploadQueueBox);
    await box.clear();
  }
}

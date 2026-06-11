import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/background_upload_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../data/repositories/photo_repository.dart';
import '../../domain/models/photo.dart';

final photoRepositoryProvider = Provider<PhotoRepository>((ref) => PhotoRepository());

// Photos for a project
final photosProvider = StateNotifierProvider.family<PhotosNotifier, AsyncValue<List<Photo>>, String>(
  (ref, projectId) => PhotosNotifier(ref.watch(photoRepositoryProvider), projectId),
);

class PhotosNotifier extends StateNotifier<AsyncValue<List<Photo>>> {
  final PhotoRepository _repo;
  final String projectId;
  PhotosNotifier(this._repo, this.projectId) : super(const AsyncValue.loading()) { load(); }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final photos = await _repo.getPhotos(projectId);
      state = AsyncValue.data(photos);
    } catch (e, st) { state = AsyncValue.error(e, st); }
  }

  /// Foreground upload: tries immediate upload; on failure enqueues to WorkManager.
  Future<void> uploadFiles({
    required List<File> files,
    String? folderId,
    void Function(int index, double progress)? onProgress,
  }) async {
    final photographerId = SupabaseService.currentUserId!;
    final existing       = state.valueOrNull ?? [];
    int sortStart        = existing.length;

    // ── SEQUENTIAL UPLOAD QUEUE ──────────────────────────────────────────────
    // Photos are processed strictly one at a time. For each photo the full
    // pipeline runs: compress → SHA1 (background isolate) → 3 parallel
    // variant uploads → DB insert. Only after ALL of that completes does the
    // next photo begin.
    //
    // ⚠️  DO NOT convert this to Future.wait / parallel execution.
    //     A 20-photo batch would open 60 simultaneous network streams, which
    //     overwhelms Android's network stack and causes timeouts for everyone.
    //     The sequential-per-photo / parallel-per-variant design is intentional.
    for (int i = 0; i < files.length; i++) {
      final photoId = const Uuid().v4();
      try {
        final photo = await _repo.uploadPhoto(
          file:      files[i],
          projectId: projectId,
          folderId:  folderId,
          sortOrder: sortStart + i,
          onProgress: (p) => onProgress?.call(i, p),
        );
        state.whenData((list) => state = AsyncValue.data([...list, photo]));

        // Remove from background queue if it was there
        await BackgroundUploadService.dequeue(photoId);
      } catch (_) {
        // Foreground failed → enqueue for background retry
        await BackgroundUploadService.enqueue(
          filePath:       files[i].path,
          projectId:      projectId,
          photographerId: photographerId,
          photoId:        photoId,
          sortOrder:      sortStart + i,
        );
      }
    }
  }

  Future<void> deletePhotos(List<String> photoIds) async {
    await _repo.deletePhotos(photoIds);
    state.whenData((list) =>
      state = AsyncValue.data(list.where((p) => !photoIds.contains(p.id)).toList()));
  }

  Future<void> moveToFolder(String photoId, String? folderId) async {
    await _repo.movePhotoToFolder(photoId, folderId);
    state.whenData((list) =>
      state = AsyncValue.data(list.map((p) =>
        p.id == photoId ? p.copyWith(folderId: folderId) : p).toList()));
  }
}

// Multi-select IDs for bulk delete
final selectedPhotoIdsProvider = StateProvider<Set<String>>((ref) => {});

// Per-file upload progress  (index → 0.0–1.0)
final uploadProgressProvider = StateProvider<Map<int, double>>((ref) => {});

// Pending background queue count
final backgroundQueueCountProvider = FutureProvider<int>(
  (_) => BackgroundUploadService.pendingCount(),
);

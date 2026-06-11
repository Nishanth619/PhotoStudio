import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../photo_upload/data/repositories/photo_repository.dart';
import '../../../photo_upload/domain/models/photo.dart';

// ─── State ───────────────────────────────────────────────────────────────────

/// Immutable snapshot of the client gallery's paging state.
class ClientGalleryState {
  final List<Photo> photos;
  final bool isLoadingFirstPage;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;

  const ClientGalleryState({
    this.photos            = const [],
    this.isLoadingFirstPage = true,
    this.isLoadingMore     = false,
    this.hasMore           = true,
    this.error,
  });

  ClientGalleryState copyWith({
    List<Photo>? photos,
    bool? isLoadingFirstPage,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
  }) =>
      ClientGalleryState(
        photos:             photos             ?? this.photos,
        isLoadingFirstPage: isLoadingFirstPage ?? this.isLoadingFirstPage,
        isLoadingMore:      isLoadingMore      ?? this.isLoadingMore,
        hasMore:            hasMore            ?? this.hasMore,
        error:              error              ?? this.error,
      );
}

// ─── Provider ────────────────────────────────────────────────────────────────

final clientGalleryProvider =
    StateNotifierProvider.family<ClientGalleryNotifier, ClientGalleryState, String>(
  (ref, projectId) => ClientGalleryNotifier(projectId),
);

// ─── Notifier ────────────────────────────────────────────────────────────────

class ClientGalleryNotifier extends StateNotifier<ClientGalleryState> {
  final String _projectId;
  final PhotoRepository _repo = PhotoRepository();
  bool _fetching = false; // guard against concurrent page fetches

  ClientGalleryNotifier(this._projectId) : super(const ClientGalleryState()) {
    loadFirstPage();
  }

  // ── 1. DATABASE PAGINATION ─────────────────────────────────────────────────

  /// Fetches page 0 and replaces any stale state.
  Future<void> loadFirstPage() async {
    if (_fetching) return;
    _fetching = true;
    state = state.copyWith(isLoadingFirstPage: true, error: null, photos: []);
    try {
      final page = await _repo.getPhotosPage(
        _projectId,
        offset:   0,
        pageSize: AppConstants.galleryPageSize,
      );
      state = state.copyWith(
        photos:             page,
        isLoadingFirstPage: false,
        hasMore:            page.length == AppConstants.galleryPageSize,
      );
      // 4. PREDICTIVE PRE-CACHING — start downloading next page's bitmaps now
      //    while the user is still looking at page 0.
      _preCacheNextPage(page);
    } catch (e) {
      state = state.copyWith(isLoadingFirstPage: false, error: e.toString());
    } finally {
      _fetching = false;
    }
  }

  /// Appends the next page of photos. Safe to call repeatedly — ignores the
  /// call if a fetch is already in flight or if there are no more pages.
  Future<void> loadNextPage() async {
    if (_fetching || !state.hasMore || state.isLoadingFirstPage) return;
    _fetching = true;
    state = state.copyWith(isLoadingMore: true);
    try {
      final offset = state.photos.length;
      final page   = await _repo.getPhotosPage(
        _projectId,
        offset:   offset,
        pageSize: AppConstants.galleryPageSize,
      );
      final merged = [...state.photos, ...page];
      state = state.copyWith(
        photos:        merged,
        isLoadingMore: false,
        hasMore:       page.length == AppConstants.galleryPageSize,
      );
      // 4. Pre-cache the NEXT-NEXT page immediately after this page arrives
      _preCacheNextPage(page);
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    } finally {
      _fetching = false;
    }
  }

  // ── 4. PREDICTIVE PRE-CACHING ──────────────────────────────────────────────

  /// Fires-and-forgets image downloads for the given [page] into the
  /// CachedNetworkImage disk + memory cache.
  ///
  /// Uses [ImageCache] (via [precacheImage]) which is tied to the root
  /// navigator's BuildContext.  We route through [CachedNetworkImageProvider]
  /// so the bytes land in the *same* cache that [WatermarkedImage] reads from,
  /// giving genuine zero-latency rendering when the user scrolls down.
  void _preCacheNextPage(List<Photo> page) {
    // We need a BuildContext to call precacheImage.  We store one lazily.
    if (_buildContext == null || page.isEmpty) return;
    final ctx = _buildContext!;
    for (final photo in page) {
      precacheImage(
        CachedNetworkImageProvider(
          photo.thumbnailUrl,
          // 3. BITMAP DOWNSAMPLING — tell the image provider to decode at the
          //    grid cell size so the OS never decompresses full-resolution
          //    pixel data into RAM.
          maxWidth:  AppConstants.thumbDecodeSizePx,
          maxHeight: AppConstants.thumbDecodeSizePx,
        ),
        ctx,
      );
    }
  }

  /// Registers the widget tree's BuildContext so _preCacheNextPage can call
  /// [precacheImage]. Called once from the gallery widget's [didChangeDependencies].
  BuildContext? _buildContext;
  void registerContext(BuildContext ctx) => _buildContext = ctx;
}

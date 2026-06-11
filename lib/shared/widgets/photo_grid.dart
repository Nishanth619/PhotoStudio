import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../features/photo_upload/domain/models/photo.dart';

class PhotoGrid extends StatelessWidget {
  final List<Photo> photos;
  final Set<String> selectedIds;
  final void Function(Photo photo)? onTap;
  final void Function(Photo photo)? onLongPress;
  final bool showSelectionOverlay;
  final bool multiSelectMode;

  const PhotoGrid({
    super.key,
    required this.photos,
    this.selectedIds = const {},
    this.onTap,
    this.onLongPress,
    this.showSelectionOverlay = false,
    this.multiSelectMode = false,
  });

  @override
  Widget build(BuildContext context) => SliverGrid(
    delegate: SliverChildBuilderDelegate(
      (context, i) => _PhotoTile(
        photo: photos[i],
        isSelected: selectedIds.contains(photos[i].id),
        onTap: () => onTap?.call(photos[i]),
        onLongPress: () => onLongPress?.call(photos[i]),
        showSelectionOverlay: showSelectionOverlay,
        multiSelectMode: multiSelectMode,
      ),
      childCount: photos.length,
    ),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: AppConstants.gridCrossAxisCount,
      crossAxisSpacing: AppConstants.gridSpacing,
      mainAxisSpacing: AppConstants.gridSpacing,
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  final Photo photo;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool showSelectionOverlay;
  final bool multiSelectMode;

  const _PhotoTile({
    required this.photo, required this.isSelected,
    required this.onTap, required this.onLongPress,
    required this.showSelectionOverlay, required this.multiSelectMode,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    onLongPress: onLongPress,
    child: Stack(fit: StackFit.expand, children: [
      CachedNetworkImage(
        imageUrl: photo.thumbnailUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: AppColors.shimmerBase,
          highlightColor: AppColors.shimmerHighlight,
          child: Container(color: AppColors.shimmerBase),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppColors.surface,
          child: const Icon(Icons.broken_image, color: AppColors.textHint),
        ),
      ),
      // Selection overlay
      if (showSelectionOverlay && isSelected)
        Container(
          color: AppColors.selectionOverlay,
          child: const Center(
            child: Icon(Icons.check_circle, color: AppColors.white, size: 32),
          ),
        ),
      // Multi-select checkbox (when in bulk-delete mode)
      if (multiSelectMode)
        Positioned(top: 6, left: 6,
          child: Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : AppColors.white.withOpacity(0.8),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 14, color: AppColors.white)
                : null,
          ),
        ),
      // Important badge
      if (photo.isImportant)
        Positioned(top: 6, right: 6,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              color: AppColors.importantBadge, shape: BoxShape.circle,
            ),
            child: const Icon(Icons.star, size: 12, color: AppColors.white),
          ),
        ),
    ]),
  );
}

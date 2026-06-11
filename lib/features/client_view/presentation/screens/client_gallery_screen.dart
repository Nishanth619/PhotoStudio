import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/watermarked_image.dart';
import '../../../photo_upload/domain/models/photo.dart';
import '../../../photo_selection/presentation/providers/selection_provider.dart';
import '../../../projects/data/repositories/project_repository.dart';
import '../../../projects/domain/models/folder.dart';
import '../../../projects/domain/models/project.dart';
import '../providers/client_gallery_provider.dart';

class ClientGalleryScreen extends ConsumerStatefulWidget {
  final String shareLink;
  final String projectId;
  const ClientGalleryScreen({super.key, required this.shareLink, required this.projectId});

  @override
  ConsumerState<ClientGalleryScreen> createState() => _ClientGalleryScreenState();
}

class _ClientGalleryScreenState extends ConsumerState<ClientGalleryScreen>
    with TickerProviderStateMixin {
  Project?       _project;
  List<Folder>   _folders    = [];
  bool           _loading    = true;
  bool           _submitting = false;
  bool           _submitted  = false;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _loadProject();
  }

  // ── 4. PRE-CACHING: register BuildContext once the widget is in the tree ──
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Give the notifier a context so it can call precacheImage()
    ref.read(clientGalleryProvider(widget.projectId).notifier)
        .registerContext(context);
  }

  Future<void> _loadProject() async {
    try {
      final repo    = ProjectRepository();
      final project = await repo.getProjectByShareLink(widget.shareLink);
      final folders = await repo.getFolders(project.id);
      final tabCount = folders.isEmpty ? 1 : folders.length + 1;
      setState(() {
        _project       = project;
        _folders       = folders;
        _tabController = TabController(length: tabCount, vsync: this);
        _loading       = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() { _tabController?.dispose(); super.dispose(); }

  Future<void> _submitSelection() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Submit Selection'),
        content: const Text(AppStrings.confirmSubmitSelection),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _submitting = true);
    try {
      final notifier = ref.read(selectionsProvider(widget.projectId).notifier);
      await NotificationService.sendSelectionCompleteNotification(
        photographerPhone: '',
        photographerEmail: '',
        clientName:    _project?.clientName ?? 'Client',
        projectName:   _project?.name ?? '',
        selectedCount: notifier.selectedCount,
        importantCount: notifier.importantCount,
      );
    } catch (_) { /* Silent — still mark as submitted */ }
    setState(() { _submitting = false; _submitted = true; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (_project == null) return Scaffold(
      body: Center(child: EmptyState(
        icon: Icons.block,
        title: 'Gallery Unavailable',
        subtitle: AppStrings.galleryBlocked,
      )),
    );

    if (_submitted) return _SubmittedScreen(clientName: _project!.clientName);

    // ── 1. PAGINATION: watch the paged state, not photosProvider ─────────────
    final galleryState = ref.watch(clientGalleryProvider(widget.projectId));

    return Scaffold(
      appBar: AppBar(
        title: Text(_project!.name),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Consumer(builder: (_, ref, __) {
              // Watch state (not notifier) for live counter
              final count = ref.watch(selectionsProvider(widget.projectId))
                  .valueOrNull?.length ?? 0;
              return Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _project!.hasSelectionLimit
                      ? '$count / ${_project!.selectionLimit}'
                      : '$count selected',
                  style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w600),
                ),
              ));
            }),
          ),
        ],
        bottom: _folders.isEmpty ? null : TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.white,
          unselectedLabelColor: AppColors.white.withOpacity(0.6),
          indicatorColor: AppColors.white,
          tabs: [
            const Tab(text: 'All'),
            ..._folders.map((f) => Tab(text: f.name)),
          ],
        ),
      ),
      body: _buildBody(galleryState),
      bottomNavigationBar: _SubmitBar(
        onSubmit: _submitSelection,
        isSubmitting: _submitting,
        projectId: widget.projectId,
        project: _project!,
      ),
    );
  }

  Widget _buildBody(ClientGalleryState galleryState) {
    if (galleryState.isLoadingFirstPage) {
      return const Center(child: CircularProgressIndicator());
    }
    if (galleryState.error != null && galleryState.photos.isEmpty) {
      return Center(child: Text(galleryState.error!));
    }
    if (galleryState.photos.isEmpty) {
      return const EmptyState(
        icon: Icons.photo_library_outlined,
        title: 'No photos yet',
        subtitle: 'Your photographer is still uploading. Check back soon.',
      );
    }

    if (_folders.isEmpty) {
      return _GalleryTab(
        photos:    galleryState.photos,
        project:   _project!,
        projectId: widget.projectId,
        isLoadingMore: galleryState.isLoadingMore,
        hasMore:       galleryState.hasMore,
        onNearEnd: () => ref
            .read(clientGalleryProvider(widget.projectId).notifier)
            .loadNextPage(),
      );
    }
    return TabBarView(
      controller: _tabController,
      children: [
        // "All" tab — paginated with infinite scroll
        _GalleryTab(
          photos:    galleryState.photos,
          project:   _project!,
          projectId: widget.projectId,
          isLoadingMore: galleryState.isLoadingMore,
          hasMore:       galleryState.hasMore,
          onNearEnd: () => ref
              .read(clientGalleryProvider(widget.projectId).notifier)
              .loadNextPage(),
        ),
        // Per-folder tabs — sub-list of already-loaded photos (no extra DB call)
        ..._folders.map((folder) => _GalleryTab(
          photos:    galleryState.photos.where((p) => p.folderId == folder.id).toList(),
          project:   _project!,
          projectId: widget.projectId,
          isLoadingMore: false,
          hasMore:       false,
          onNearEnd: () {},
        )),
      ],
    );
  }
}

// ─── Single tab of photos ─────────────────────────────────────────────────────
//
// 1. DATABASE PAGINATION  — receives [photos] already trimmed to loaded pages;
//    fires [onNearEnd] via [NotificationListener] when the user nears the
//    bottom edge of the scroll view.
//
// 2. UI VIRTUALIZATION    — SliverGrid uses [SliverChildBuilderDelegate] which
//    is natively lazy: only widgets currently on screen are constructed.
//    Off-screen cells are destroyed and their memory recycled automatically.
//
// 3. BITMAP DOWNSAMPLING  — each WatermarkedImage passes thumbDecodeSizePx so
//    CachedNetworkImage only decodes 220×220px into RAM.
//
// 4. PRE-CACHING          — handled by ClientGalleryNotifier._preCacheNextPage
//    each time a new page arrives.

class _GalleryTab extends ConsumerWidget {
  final List<Photo>  photos;
  final Project      project;
  final String       projectId;
  final bool         isLoadingMore;
  final bool         hasMore;
  final VoidCallback onNearEnd;

  const _GalleryTab({
    required this.photos,
    required this.project,
    required this.projectId,
    required this.isLoadingMore,
    required this.hasMore,
    required this.onNearEnd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (photos.isEmpty) return const EmptyState(
      icon: Icons.photo_outlined,
      title: 'No photos in this folder',
      subtitle: '',
    );

    // 1. PAGINATION: trigger next-page fetch 600px before the list end
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (!hasMore || isLoadingMore) return false;
        final metrics = notification.metrics;
        final remaining = metrics.maxScrollExtent - metrics.pixels;
        if (remaining < AppConstants.galleryPrefetchLeadPx) onNearEnd();
        return false;
      },
      child: CustomScrollView(slivers: [

        // Instruction banner
        SliverToBoxAdapter(child: Container(
          color: AppColors.primarySurface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            const Icon(Icons.info_outline, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'Tap to select  •  Long press to preview  •  ⭐ to mark important',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
            )),
          ]),
        )),

        // Over-limit warning
        Consumer(builder: (_, ref, __) {
          final count = ref.watch(selectionsProvider(projectId)).valueOrNull?.length ?? 0;
          final isOver = project.hasSelectionLimit && count > project.selectionLimit;
          if (!isOver) return const SliverToBoxAdapter(child: SizedBox.shrink());
          return SliverToBoxAdapter(child: Container(
            color: AppColors.warning.withOpacity(0.1),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              const Icon(Icons.warning_amber, size: 16, color: AppColors.warning),
              const SizedBox(width: 8),
              Text(
                'Over the ${project.selectionLimit} photo limit. Please deselect some.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning),
              ),
            ]),
          ));
        }),

        // 2. UI VIRTUALIZATION: SliverChildBuilderDelegate is lazy by design —
        //    Flutter only calls the builder for visible indices.
        // 3. BITMAP DOWNSAMPLING: memCacheWidth/Height passed to WatermarkedImage.
        SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final photo = photos[i];
              return Consumer(builder: (context, ref, _) {
                final selections  = ref.watch(selectionsProvider(projectId));
                final isSelected  = selections.valueOrNull?.any((s) => s.photoId == photo.id) ?? false;
                final isImportant = selections.valueOrNull?.any((s) => s.photoId == photo.id && s.isImportant) ?? false;

                return GestureDetector(
                  onTap:       () => ref.read(selectionsProvider(projectId).notifier).toggle(photo.id),
                  onLongPress: () => _openFullscreen(context, ref, photos, i, projectId),
                  child: Stack(fit: StackFit.expand, children: [

                    // 3. BITMAP DOWNSAMPLING ──────────────────────────────────
                    WatermarkedImage(
                      imageUrl:      photo.thumbnailUrl,
                      fit:           BoxFit.cover,
                      watermark:     project.isDownloadDisabled,
                      watermarkText: 'PREVIEW',
                      memCacheWidth:  AppConstants.thumbDecodeSizePx,
                      memCacheHeight: AppConstants.thumbDecodeSizePx,
                    ),

                    // Selection overlay
                    if (isSelected)
                      Container(
                        color: AppColors.selectionOverlay,
                        child: const Center(
                          child: Icon(Icons.check_circle, color: AppColors.white, size: 32),
                        ),
                      ),

                    // Star button
                    Positioned(
                      bottom: 6, right: 6,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          final notifier = ref.read(selectionsProvider(projectId).notifier);
                          if (!isSelected) {
                            notifier.toggle(photo.id).then((_) => notifier.toggleImportant(photo.id));
                          } else {
                            notifier.toggleImportant(photo.id);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isImportant ? AppColors.importantBadge : Colors.black45,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isImportant ? Icons.star : Icons.star_border,
                            size: 16, color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                  ]),
                );
              });
            },
            childCount: photos.length,
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount:  AppConstants.gridCrossAxisCount,
            crossAxisSpacing: AppConstants.gridSpacing,
            mainAxisSpacing:  AppConstants.gridSpacing,
          ),
        ),

        // "Load more" spinner at the bottom of the list
        if (isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),

        // End-of-gallery message
        if (!hasMore && !isLoadingMore)
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(
              'All ${photos.length} photos loaded',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint),
            )),
          )),

        const SliverToBoxAdapter(child: SizedBox(height: 80)),
      ]),
    );
  }

  void _openFullscreen(BuildContext context, WidgetRef ref,
      List<Photo> photos, int index, String projectId) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: _ClientFullscreen(photos: photos, initialIndex: index, projectId: projectId),
      ),
    ));
  }
}

// ─── Fullscreen swipe viewer ──────────────────────────────────────────────────
class _ClientFullscreen extends ConsumerStatefulWidget {
  final List<Photo> photos;
  final int initialIndex;
  final String projectId;
  const _ClientFullscreen({required this.photos, required this.initialIndex, required this.projectId});

  @override
  ConsumerState<_ClientFullscreen> createState() => _ClientFullscreenState();
}

class _ClientFullscreenState extends ConsumerState<_ClientFullscreen> {
  late PageController _pageController;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current        = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() { _pageController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final photo       = widget.photos[_current];
    final selections  = ref.watch(selectionsProvider(widget.projectId));
    final isSelected  = selections.valueOrNull?.any((s) => s.photoId == photo.id) ?? false;
    final isImportant = selections.valueOrNull?.any((s) => s.photoId == photo.id && s.isImportant) ?? false;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_current + 1} / ${widget.photos.length}',
          style: const TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: Icon(
              isImportant ? Icons.star : Icons.star_border,
              color: isImportant ? AppColors.importantBadge : Colors.white,
            ),
            tooltip: 'Mark Important',
            onPressed: () {
              final notifier = ref.read(selectionsProvider(widget.projectId).notifier);
              if (!isSelected) {
                notifier.toggle(photo.id).then((_) => notifier.toggleImportant(photo.id));
              } else {
                notifier.toggleImportant(photo.id);
              }
            },
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.photos.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => InteractiveViewer(
          child: Center(
            child: Image.network(
              widget.photos[i].previewUrl, fit: BoxFit.contain,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child : const Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isSelected ? AppColors.error : AppColors.primary,
              minimumSize: const Size(double.infinity, 52),
            ),
            onPressed: () =>
                ref.read(selectionsProvider(widget.projectId).notifier).toggle(photo.id),
            icon: Icon(isSelected ? Icons.remove_circle_outline : Icons.check_circle_outline),
            label: Text(isSelected ? 'Deselect' : 'Select This Photo'),
          ),
        ),
      ),
    );
  }
}

// ─── Submit bar ───────────────────────────────────────────────────────────────
class _SubmitBar extends ConsumerWidget {
  final VoidCallback onSubmit;
  final bool isSubmitting;
  final String projectId;
  final Project project;
  const _SubmitBar({required this.onSubmit, required this.isSubmitting,
    required this.projectId, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch state value (not .notifier) for live rebuilds
    final count = ref.watch(selectionsProvider(projectId)).valueOrNull?.length ?? 0;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: AppColors.white,
          boxShadow: [BoxShadow(color: AppColors.border, blurRadius: 8, offset: Offset(0, -2))],
        ),
        child: ElevatedButton.icon(
          onPressed: count > 0 && !isSubmitting ? onSubmit : null,
          icon: isSubmitting
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.send),
          label: Text(count > 0
              ? 'Submit $count Photos'
              : 'Select photos first'),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
        ),
      ),
    );
  }
}

// ─── Success screen ───────────────────────────────────────────────────────────
class _SubmittedScreen extends StatelessWidget {
  final String? clientName;
  const _SubmittedScreen({this.clientName});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: AppColors.primarySurface, borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(Icons.check_circle, size: 60, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(AppStrings.selectionSubmitted,
            style: AppTextStyles.displayMedium, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            'Your photographer has been notified and will get to work on your favorites!',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ]),
      ),
    ),
  );
}

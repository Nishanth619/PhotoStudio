import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/photo_grid.dart';
import '../../../projects/domain/models/folder.dart';
import '../../../projects/presentation/providers/project_provider.dart';
import '../providers/upload_provider.dart';
import '../../domain/models/photo.dart';

class PhotoUploadScreen extends ConsumerStatefulWidget {
  final String projectId;
  const PhotoUploadScreen({super.key, required this.projectId});
  @override
  ConsumerState<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends ConsumerState<PhotoUploadScreen> {
  bool           _uploading        = false;
  bool           _uploadComplete   = false;
  int            _totalFiles       = 0;
  int            _doneFiles        = 0;
  // BUG FIX: tracks which file indices have already been counted as done.
  // onProgress can fire multiple times at >= 1.0 per file (once from
  // emitProgress() and once from the explicit onProgress?.call(1.00) at the
  // end of uploadPhoto). Without this guard _doneFiles overshoots _totalFiles.
  final Set<int> _completedFileIndices = {};
  bool           _multiSelectMode  = false;
  String?        _activeFolderId;

  // ── Folder management ─────────────────────────────────────────────────────

  Future<void> _createFolder() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(AppStrings.addFolder),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: AppStrings.folderName),
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(foldersProvider(widget.projectId).notifier).create(name);
  }

  Future<void> _deleteFolder(Folder folder) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        content: Text('Delete folder "${folder.name}"? Photos inside will be moved to root.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.delete, style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(foldersProvider(widget.projectId).notifier).delete(folder.id);
    if (_activeFolderId == folder.id) setState(() => _activeFolderId = null);
  }

  // ── Upload ────────────────────────────────────────────────────────────────

  Future<void> _pickAndUpload() async {
    // BUG FIX 1: Using FileType.custom with explicit image extensions forces
    // Android to open the SYSTEM Documents picker (ACTION_OPEN_DOCUMENT) instead
    // of the gallery app. The Documents picker reliably supports multi-select on
    // ALL Android versions and OEM ROMs (Samsung, Xiaomi, Oppo, etc.) whereas
    // the gallery intent is notorious for ignoring allowMultiple on custom launchers.
    final result = await FilePicker.platform.pickFiles(
      type:          FileType.custom,
      allowMultiple: true,
      allowedExtensions: const [
        'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif',
        'raw', 'cr2', 'cr3', 'nef', 'arw', 'dng', 'orf', 'rw2',
      ],
    );
    if (result == null || result.files.isEmpty) return;

    final files = result.files
        .where((f) => f.path != null)
        .map((f) => File(f.path!))
        .toList();

    setState(() {
      _uploading             = true;
      _uploadComplete        = false;
      _totalFiles            = files.length;
      _doneFiles             = 0;
      _completedFileIndices.clear(); // reset per-batch tracking
    });

    await ref.read(photosProvider(widget.projectId).notifier).uploadFiles(
      files: files,
      folderId: _activeFolderId,
      onProgress: (index, progress) {
        // BUG FIX: only increment _doneFiles the FIRST time each file index
        // reaches 100%. onProgress fires at 1.0 twice per file:
        //   1. When emitProgress() reaches (sentO+sentP+sentT)/total == 1.0
        //   2. When uploadPhoto() calls onProgress?.call(1.00) explicitly
        // Without this guard a 4-file batch would show 8/4, 10-file → 20/10.
        if (progress >= 1.0 && mounted && _completedFileIndices.add(index)) {
          setState(() => _doneFiles++);
        }
      },
    );

    // Guard: widget may have been disposed during the long upload
    if (!mounted) return;

    // Refresh project photo counts. Wrapped in try-catch so that a network
    // hiccup here never prevents the Done button from showing.
    // BUG FIX: Without this guard an exception from load() would propagate
    // up and _uploadComplete would never be set to true.
    try {
      await ref.read(projectsProvider.notifier).load();
    } catch (_) {
      // Non-fatal — counts will update next time the detail screen refreshes
    }

    if (!mounted) return;
    setState(() {
      _uploading      = false;
      _uploadComplete = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_totalFiles photo${_totalFiles != 1 ? 's' : ''} uploaded successfully!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ));
  }

  // BUG FIX 2: Navigate back and let the freshly-loaded projectsProvider
  // automatically show the updated counts on the detail screen.
  void _finishUploading() {
    setState(() => _uploadComplete = false);
    context.pushReplacement('/projects/${widget.projectId}/share');
  }

  Future<void> _deleteSelected() async {
    final ids = ref.read(selectedPhotoIdsProvider);
    if (ids.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        content: Text('Delete ${ids.length} selected photo(s)?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.delete, style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(photosProvider(widget.projectId).notifier).deletePhotos(ids.toList());
    ref.read(selectedPhotoIdsProvider.notifier).state = {};
    setState(() => _multiSelectMode = false);
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync  = ref.watch(photosProvider(widget.projectId));
    final foldersAsync = ref.watch(foldersProvider(widget.projectId));
    final selectedIds  = ref.watch(selectedPhotoIdsProvider);
    final queueAsync   = ref.watch(backgroundQueueCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: _multiSelectMode
            ? Text('${selectedIds.length} selected')
            : const Text(AppStrings.uploadPhotos),
        actions: [
          // Background queue badge
          queueAsync.whenOrNull(data: (count) => count > 0
              ? Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Tooltip(
                    message: '$count uploads pending in background',
                    child: Stack(children: [
                      const IconButton(icon: Icon(Icons.cloud_upload_outlined), onPressed: null),
                      Positioned(top: 6, right: 6,
                        child: Container(
                          width: 16, height: 16,
                          decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
                          child: Center(child: Text('$count',
                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
                        )),
                    ]),
                  ),
                )
              : null) ?? const SizedBox.shrink(),
          if (_multiSelectMode) ...[
            if (selectedIds.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: _deleteSelected, tooltip: AppStrings.bulkDelete,
              ),
            TextButton(
              onPressed: () {
                ref.read(selectedPhotoIdsProvider.notifier).state = {};
                setState(() => _multiSelectMode = false);
              },
              child: const Text(AppStrings.cancel),
            ),
          ] else ...[
            IconButton(icon: const Icon(Icons.create_new_folder_outlined),
              onPressed: _createFolder, tooltip: AppStrings.addFolder),
            TextButton(onPressed: () => setState(() => _multiSelectMode = true),
              child: const Text('Select')),
          ],
        ],
      ),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [


        // ── Upload progress banner ────────────────────────────────────────
        if (_uploading)
          Container(
            color: AppColors.primarySurface,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(AppStrings.uploading, style: AppTextStyles.labelLarge),
                Text('$_doneFiles / $_totalFiles', style: AppTextStyles.labelMedium),
              ]),
              const SizedBox(height: 8),
              LinearPercentIndicator(
                percent: _totalFiles > 0 ? (_doneFiles / _totalFiles).clamp(0.0, 1.0) : 0,
                lineHeight: 6,
                backgroundColor: AppColors.border,
                progressColor: AppColors.primary,
                barRadius: const Radius.circular(3),
                padding: EdgeInsets.zero,
              ),
            ]),
          ),

        // ── Upload-complete Done banner (BUG FIX 2) ──────────────────────
        if (_uploadComplete)
          Container(
            color: Colors.green.shade50,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$_totalFiles photo${_totalFiles != 1 ? 's' : ''} uploaded!',
                  style: AppTextStyles.labelLarge,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _finishUploading,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Done'),
              ),
            ]),
          ),

        // ── Folder tab bar ────────────────────────────────────────────────
        foldersAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (folders) {
            if (folders.isEmpty) return const SizedBox.shrink();
            return SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  // "All" chip
                  _FolderChip(
                    label: 'All',
                    selected: _activeFolderId == null,
                    onTap: () => setState(() => _activeFolderId = null),
                  ),
                  ...folders.map((f) => _FolderChip(
                    label: f.name,
                    selected: _activeFolderId == f.id,
                    onTap: () => setState(() => _activeFolderId = f.id),
                    onLongPress: () => _deleteFolder(f),
                  )),
                ],
              ),
            );
          },
        ),

        // ── Photo grid ────────────────────────────────────────────────────
        Expanded(child: photosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:   (e, _) => Center(child: Text(e.toString())),
          data: (allPhotos) {
            // Filter by active folder
            final photos = _activeFolderId == null
                ? allPhotos
                : allPhotos.where((p) => p.folderId == _activeFolderId).toList();

            if (allPhotos.isEmpty) return EmptyState(
              icon: Icons.photo_library_outlined,
              title: AppStrings.noPhotos,
              subtitle: AppStrings.noPhotosHint,
              actionLabel: AppStrings.uploadPhotos,
              onAction: _pickAndUpload,
            );

            if (photos.isEmpty) return EmptyState(
              icon: Icons.folder_open,
              title: 'No photos in this folder',
              subtitle: 'Upload photos here or move them from All',
              actionLabel: 'Upload Here',
              onAction: _pickAndUpload,
            );

            return RefreshIndicator(
              onRefresh: () => ref.read(photosProvider(widget.projectId).notifier).load(),
              child: CustomScrollView(slivers: [
                PhotoGrid(
                  photos: photos,
                  selectedIds: selectedIds,
                  multiSelectMode: _multiSelectMode,
                  onTap: (photo) {
                    if (_multiSelectMode) {
                      final current = ref.read(selectedPhotoIdsProvider);
                      final updated = Set<String>.from(current);
                      updated.contains(photo.id) ? updated.remove(photo.id) : updated.add(photo.id);
                      ref.read(selectedPhotoIdsProvider.notifier).state = updated;
                    } else {
                      _showFullscreen(context, photos, photos.indexOf(photo));
                    }
                  },
                  onLongPress: (photo) {
                    if (!_multiSelectMode) {
                      setState(() => _multiSelectMode = true);
                      ref.read(selectedPhotoIdsProvider.notifier).state = {photo.id};
                    }
                  },
                ),
              ]),
            );
          },
        )),
      ]),
      floatingActionButton: (!_uploading && !_multiSelectMode && !_uploadComplete)
          ? FloatingActionButton.extended(
              onPressed: _pickAndUpload,
              icon: const Icon(Icons.add_photo_alternate),
              label: Text(_activeFolderId != null ? 'Add to Folder' : 'Add Photos'),
            )
          : null,
    );
  }

  void _showFullscreen(BuildContext ctx, List<Photo> photos, int initial) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (_) => _FullscreenViewer(photos: photos, initialIndex: initial),
    ));
  }
}

class _FolderChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _FolderChip({required this.label, required this.selected,
    required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    onLongPress: onLongPress,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? AppColors.primary : AppColors.border),
      ),
      child: Text(label, style: TextStyle(
        color: selected ? Colors.white : AppColors.textSecondary,
        fontSize: 13, fontWeight: FontWeight.w500,
      )),
    ),
  );
}

class _FullscreenViewer extends StatefulWidget {
  final List<Photo> photos;
  final int initialIndex;
  const _FullscreenViewer({required this.photos, required this.initialIndex});

  @override
  State<_FullscreenViewer> createState() => _FullscreenViewerState();
}

class _FullscreenViewerState extends State<_FullscreenViewer> {
  late PageController _ctrl;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _ctrl    = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black, foregroundColor: Colors.white,
      title: Text('${_current + 1} / ${widget.photos.length}',
        style: const TextStyle(color: Colors.white)),
    ),
    body: PageView.builder(
      controller: _ctrl,
      itemCount: widget.photos.length,
      onPageChanged: (i) => setState(() => _current = i),
      itemBuilder: (_, i) => InteractiveViewer(
        child: Center(
          child: Image.network(widget.photos[i].previewUrl, fit: BoxFit.contain,
            loadingBuilder: (_, child, p) =>
              p == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white))),
        ),
      ),
    ),
  );
}

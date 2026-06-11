import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../photo_upload/domain/models/photo.dart';
import '../../../photo_upload/presentation/providers/upload_provider.dart';
import '../providers/selection_provider.dart';

class SelectionResultsScreen extends ConsumerStatefulWidget {
  final String projectId;
  const SelectionResultsScreen({super.key, required this.projectId});
  @override
  ConsumerState<SelectionResultsScreen> createState() => _SelectionResultsScreenState();
}

class _SelectionResultsScreenState extends ConsumerState<SelectionResultsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _downloadingCsv = false;
  bool _downloadingZip = false;
  double _zipProgress  = 0;
  String _zipStatus    = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  Future<void> _downloadFilenames() async {
    setState(() => _downloadingCsv = true);
    try {
      final csv = await ref.read(selectionsProvider(widget.projectId).notifier).getFilenamesCsv();
      final dir  = await getTemporaryDirectory();
      final file = File('${dir.path}/selected_filenames.csv');
      await file.writeAsString(csv);
      await Share.shareXFiles([XFile(file.path)], text: 'Selected photo filenames');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _downloadingCsv = false);
    }
  }

  Future<void> _downloadZip() async {
    final photosAsync = ref.read(photosProvider(widget.projectId));
    final allPhotos   = photosAsync.valueOrNull ?? [];
    final notifier    = ref.read(selectionsProvider(widget.projectId).notifier);

    // 🔴 FIX: Check the selections table notifier, not the photo table!
    final selected    = allPhotos.where((p) => notifier.isSelected(p.id)).toList();

    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No photos selected yet')));
      return;
    }

    setState(() { _downloadingZip = true; _zipProgress = 0; _zipStatus = 'Preparing...'; });

    try {
      final tmpDir  = await getTemporaryDirectory();
      final zipFile = File('${tmpDir.path}/selected_photos.zip');
      final encoder = ZipFileEncoder();
      encoder.create(zipFile.path);

      final dio = Dio();

      for (int i = 0; i < selected.length; i++) {
        final photo = selected[i];
        setState(() {
          _zipStatus   = 'Downloading ${i + 1}/${selected.length}…';
          _zipProgress = i / selected.length;
        });

        final localPath = '${tmpDir.path}/${photo.filename}';
        await dio.download(photo.originalUrl, localPath);
        encoder.addFile(File(localPath), photo.filename);
        await File(localPath).delete();
      }

      encoder.close();
      setState(() { _zipStatus = 'Zipping complete!'; _zipProgress = 1.0; });

      await Share.shareXFiles(
        [XFile(zipFile.path, mimeType: 'application/zip')],
        text: 'Selected photos (${selected.length} files)',
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ZIP failed: $e')));
    } finally {
      if (mounted) setState(() { _downloadingZip = false; _zipProgress = 0; _zipStatus = ''; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync     = ref.watch(photosProvider(widget.projectId));
    // 🔴 FIX: Watch selections so the UI updates instantly
    final selectionsAsync = ref.watch(selectionsProvider(widget.projectId)); 
    final notifier        = ref.read(selectionsProvider(widget.projectId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Selection Results'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'All Selected (${notifier.selectedCount})'),
            Tab(text: 'Important (${notifier.importantCount})'),
          ],
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(AppConstants.pagePadding),
          child: Column(children: [
            if (_downloadingZip) ...[
              Row(children: [
                const Icon(Icons.archive, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_zipStatus, style: AppTextStyles.labelMedium),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: _zipProgress,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ])),
              ]),
              const SizedBox(height: 12),
            ],
            Row(children: [
              Expanded(child: AppButton(
                label: 'Filenames CSV',
                outlined: true,
                isLoading: _downloadingCsv,
                onPressed: _downloadFilenames,
                icon: Icons.table_chart_outlined,
              )),
              const SizedBox(width: 12),
              Expanded(child: AppButton(
                label: AppStrings.downloadZip,
                isLoading: _downloadingZip,
                onPressed: _downloadingZip ? null : _downloadZip,
                icon: Icons.download,
              )),
            ]),
          ]),
        ),
        const Divider(height: 1),
        Expanded(child: TabBarView(
          controller: _tabController,
          children: [
            _PhotoTab(
              photosAsync: photosAsync,
              notifier: notifier, // 🔴 Pass the notifier here
              filterImportant: false,
              emptyTitle: AppStrings.noSelections,
              emptySubtitle: AppStrings.clientHasntSelected,
            ),
            _PhotoTab(
              photosAsync: photosAsync,
              notifier: notifier, // 🔴 Pass the notifier here
              filterImportant: true,
              emptyTitle: 'No important photos',
              emptySubtitle: 'Client has not flagged any photos as important yet',
            ),
          ],
        )),
      ]),
    );
  }
}

class _PhotoTab extends StatelessWidget {
  final AsyncValue<List<Photo>> photosAsync;
  final SelectionsNotifier notifier;
  final bool filterImportant;
  final String emptyTitle, emptySubtitle;
  
  const _PhotoTab({
    required this.photosAsync, 
    required this.notifier, 
    required this.filterImportant,
    required this.emptyTitle, 
    required this.emptySubtitle,
  });

  @override
  Widget build(BuildContext context) => photosAsync.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error:   (e, _) => Center(child: Text(e.toString())),
    data: (photos) {
      
      // 🔴 FIX: Check notifier to see if it's selected, not the photo table!
      final selected = photos.where((p) =>
        notifier.isSelected(p.id) && (!filterImportant || notifier.isImportant(p.id))
      ).toList();

      if (selected.isEmpty) return EmptyState(
        icon: filterImportant ? Icons.star_outline : Icons.photo_library_outlined,
        title: emptyTitle, subtitle: emptySubtitle,
      );
      
      return GridView.builder(
        padding: const EdgeInsets.all(AppConstants.gridSpacing),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: AppConstants.gridCrossAxisCount,
          crossAxisSpacing: AppConstants.gridSpacing,
          mainAxisSpacing: AppConstants.gridSpacing,
        ),
        itemCount: selected.length,
        itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
          Image.network(selected[i].thumbnailUrl, fit: BoxFit.cover),
          if (notifier.isImportant(selected[i].id))
            Positioned(top: 4, right: 4, child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: AppColors.importantBadge, shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star, size: 12, color: Colors.white),
            )),
        ]),
      );
    },
  );
}

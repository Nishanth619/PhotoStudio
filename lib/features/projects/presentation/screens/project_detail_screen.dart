import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/models/project.dart';
import '../providers/project_provider.dart';

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ProjectDetailScreen({super.key, required this.projectId});
  @override
  ConsumerState<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  Project? _project(AsyncValue<List<Project>> async) =>
      async.valueOrNull?.where((p) => p.id == widget.projectId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    final project = _project(projectsAsync);

    if (project == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _onMenuAction(v, project),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'duplicate',
                child: ListTile(leading: Icon(Icons.copy_outlined), title: Text(AppStrings.duplicateProject), dense: true)),
              // Fix #3: Duplicate album (separate link for bride/groom family)
              if (project.isShared)
                const PopupMenuItem(value: 'duplicate_album',
                  child: ListTile(leading: Icon(Icons.photo_album_outlined), title: Text('Duplicate Gallery Link'), dense: true)),
              const PopupMenuItem(value: 'archive',
                child: ListTile(
                  leading: Icon(Icons.archive_outlined, color: AppColors.error),
                  title: Text(AppStrings.archiveProject, style: TextStyle(color: AppColors.error)),
                  dense: true,
                )),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: AppStrings.photos),
            Tab(text: AppStrings.share),
            Tab(text: AppStrings.settings),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PhotosTab(project: project),
          _ShareTab(project: project),
          _SettingsTab(project: project),
        ],
      ),
    );
  }

  Future<void> _onMenuAction(String action, Project project) async {
    switch (action) {
      case 'duplicate':
        await ref.read(projectsProvider.notifier).duplicate(project);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project duplicated successfully')));

      case 'duplicate_album':
        // Fix #3: Generate a second share link for the same project
        // (e.g. bride's family vs groom's family get separate links)
        await _duplicateAlbumLink(project);

      case 'archive':
        final confirm = await _confirm(AppStrings.confirmArchive);
        if (confirm == true) {
          await ref.read(projectsProvider.notifier).archive(project.id);
          if (mounted) context.pop();
        }
    }
  }

  /// Creates a duplicate project (no photos) pre-wired to the same client,
  /// then immediately generates its own share link — so bride's family and
  /// groom's family each get their own independent PIN + gallery link.
  Future<void> _duplicateAlbumLink(Project source) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Duplicate Gallery Link'),
        content: const Text(
          'This creates a separate gallery link (e.g. for the other family side). '
          'They will get their own PIN and can make independent photo selections.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      // Duplicate the project structure
      final copy = await ref.read(projectsProvider.notifier).duplicate(source);
      // Immediately generate a share link for the copy
      final shared = await ref.read(projectsProvider.notifier).generateShareLink(copy.id);

      if (mounted) _showDuplicateLinkDialog(shared);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _showDuplicateLinkDialog(Project project) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New Gallery Link Created'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Share these details with the second family:', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          _CopyRow(label: 'Link', value: project.shareLink ?? ''),
          const SizedBox(height: 8),
          _CopyRow(label: 'PIN', value: project.sharePin ?? ''),
        ]),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirm(String msg) => showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, true),
          child: const Text(AppStrings.confirm, style: TextStyle(color: AppColors.error))),
      ],
    ),
  );
}

// ─── Photos tab ───────────────────────────────────────────────────────────────
class _PhotosTab extends ConsumerWidget {
  final Project project;
  const _PhotosTab({required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
    padding: const EdgeInsets.all(AppConstants.pagePadding),
    children: [
      Row(children: [
        _StatCard(label: 'Photos',   value: project.photoCount.toString()),
        const SizedBox(width: 12),
        _StatCard(label: 'Selected', value: project.selectedCount.toString()),
      ]),
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: () => context.push('/projects/${project.id}/upload'),
        icon: const Icon(Icons.upload), label: const Text(AppStrings.uploadPhotos),
      ),
      if (project.selectedCount > 0) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.push('/projects/${project.id}/results'),
          icon: const Icon(Icons.checklist), label: const Text('View Selections'),
        ),
      ],
      if (project.isShared) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.push('/projects/${project.id}/album'),
          icon: const Icon(Icons.photo_album_outlined),
          label: const Text(AppStrings.signatureAlbum),
        ),
      ],
    ],
  );
}

class _StatCard extends StatelessWidget {
  final String label, value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        Text(value, style: AppTextStyles.displayMedium.copyWith(color: AppColors.primary)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.labelSmall),
      ]),
    ),
  );
}

// ─── Share tab ────────────────────────────────────────────────────────────────
class _ShareTab extends ConsumerWidget {
  final Project project;
  const _ShareTab({required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Define your base URL
	const String webBaseUrl = "https://premagic-48564.web.app/gallery";
    
    // 2. Combine them for the UI
    final String fullGalleryUrl = project.shareLink != null 
        ? "$webBaseUrl/${project.shareLink}" 
        : "";

    return ListView(
      padding: const EdgeInsets.all(AppConstants.pagePadding),
      children: [
        if (!project.isShared) ...[
          const SizedBox(height: 16),
          const Center(child: Icon(Icons.share, size: 64, color: AppColors.primary)),
          const SizedBox(height: 16),
          const Text('Share gallery with client',
            style: AppTextStyles.headingMedium, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => context.push('/projects/${project.id}/share'),
            icon: const Icon(Icons.send), label: const Text(AppStrings.shareWithClient),
          ),
        ] else ...[
          // THIS IS THE FIX: It now shows the full URL on the screen!
          _InfoTile(label: 'Share Link', value: fullGalleryUrl),
          const SizedBox(height: 12),
          _InfoTile(label: 'PIN',        value: project.sharePin ?? ''),
          const SizedBox(height: 12),
          _InfoTile(label: 'Expires',    value: Formatters.date(project.shareExpiresAt)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => context.push('/projects/${project.id}/share'),
            icon: const Icon(Icons.refresh), label: const Text('Resend / Manage'),
          ),
        ],
      ],
    );
  }
}

// ─── MISSING INFOTILE WIDGET ADDED BACK IN ─────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final String label, value;
  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyles.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.bodyMedium),
      ])),
      IconButton(
        icon: const Icon(Icons.copy, size: 18, color: AppColors.textHint),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied!')));
        },
      ),
    ]),
  );
}

// ─── Settings tab ─────────────────────────────────────────────────────────────
class _SettingsTab extends ConsumerStatefulWidget {
  final Project project;
  const _SettingsTab({required this.project});
  @override
  ConsumerState<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<_SettingsTab> {
  late bool _downloadDisabled;
  late bool _blocked;

  @override
  void initState() {
    super.initState();
    _downloadDisabled = widget.project.isDownloadDisabled;
    _blocked          = widget.project.isBlocked;
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppConstants.pagePadding),
    children: [
      SwitchListTile(
        title: const Text(AppStrings.disableDownload),
        subtitle: const Text('Clients can view and select but cannot download files'),
        value: _downloadDisabled,
        onChanged: (v) async {
          setState(() => _downloadDisabled = v);
          await ref.read(projectsProvider.notifier).update(
            widget.project.copyWith(isDownloadDisabled: v));
        },
      ),
      const Divider(),
      SwitchListTile(
        title: Text(AppStrings.blockAlbum,
          style: TextStyle(color: _blocked ? AppColors.error : null)),
        subtitle: const Text('Fully revoke all client access to this gallery'),
        value: _blocked,
        onChanged: (_) async {
          if (!_blocked) {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                content: const Text(AppStrings.confirmBlockAlbum),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text(AppStrings.cancel)),
                  TextButton(onPressed: () => Navigator.pop(context, true), child: const Text(AppStrings.confirm)),
                ],
              ),
            );
            if (confirm != true) return;
          }
          setState(() => _blocked = !_blocked);
          await ref.read(projectsProvider.notifier).update(
            widget.project.copyWith(isBlocked: _blocked));
        },
      ),
    ],
  );
}

class _CopyRow extends StatelessWidget {
  final String label, value;
  const _CopyRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(children: [
    Text('$label: ', style: AppTextStyles.labelLarge),
    Expanded(child: Text(value, style: AppTextStyles.bodyMedium, overflow: TextOverflow.ellipsis)),
    IconButton(
      icon: const Icon(Icons.copy, size: 18),
      onPressed: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied!')));
      },
    ),
  ]);
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/models/project.dart';
import '../providers/project_provider.dart';

class ProjectsListScreen extends ConsumerStatefulWidget {
  const ProjectsListScreen({super.key});
  @override
  ConsumerState<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends ConsumerState<ProjectsListScreen> {
  String _search = '';
  ProjectStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final projectsAsync = ref.watch(projectsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.projects),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/projects/new'),
            tooltip: AppStrings.newProject,
          ),
        ],
      ),
      body: Column(children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            onChanged: (v) => setState(() => _search = v.toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search projects...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _search = ''))
                  : null,
            ),
          ),
        ),
        // Status filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            _FilterChip(label: 'All',      selected: _filterStatus == null,
              onTap: () => setState(() => _filterStatus = null)),
            const SizedBox(width: 8),
            _FilterChip(label: AppStrings.active,    selected: _filterStatus == ProjectStatus.active,
              onTap: () => setState(() => _filterStatus = ProjectStatus.active)),
            const SizedBox(width: 8),
            _FilterChip(label: AppStrings.shared,    selected: _filterStatus == ProjectStatus.shared,
              onTap: () => setState(() => _filterStatus = ProjectStatus.shared)),
            const SizedBox(width: 8),
            _FilterChip(label: AppStrings.completed, selected: _filterStatus == ProjectStatus.completed,
              onTap: () => setState(() => _filterStatus = ProjectStatus.completed)),
          ]),
        ),
        Expanded(child: projectsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (projects) {
            final filtered = projects.where((p) {
              final matchSearch = _search.isEmpty || p.name.toLowerCase().contains(_search)
                  || (p.clientName?.toLowerCase().contains(_search) ?? false);
              final matchStatus = _filterStatus == null || p.status == _filterStatus;
              return matchSearch && matchStatus;
            }).toList();

            if (filtered.isEmpty) return EmptyState(
              icon: Icons.folder_open,
              title: _search.isNotEmpty ? 'No results' : AppStrings.noProjects,
              subtitle: _search.isNotEmpty ? 'Try a different search' : AppStrings.noProjectsHint,
              actionLabel: _search.isEmpty ? AppStrings.newProject : null,
              onAction: _search.isEmpty ? () => context.push('/projects/new') : null,
            );

            return RefreshIndicator(
              onRefresh: () => ref.read(projectsProvider.notifier).load(),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppConstants.pagePadding),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _ProjectCard(
                  project: filtered[i],
                  onTap: () => context.push('/projects/${filtered[i].id}'),
                ),
              ),
            );
          },
        )),
      ]),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: selected ? AppColors.primary : AppColors.border),
      ),
      child: Text(label, style: TextStyle(
        color: selected ? AppColors.white : AppColors.textSecondary,
        fontSize: 13, fontWeight: FontWeight.w500,
      )),
    ),
  );
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  const _ProjectCard({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(project.name, style: AppTextStyles.headingSmall)),
            _StatusBadge(status: project.status),
          ]),
          if (project.clientName != null) ...[
            const SizedBox(height: 4),
            Text(project.clientName!, style: AppTextStyles.bodySmall),
          ],
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.photo_outlined, size: 16, color: AppColors.textHint),
            const SizedBox(width: 4),
            Text(Formatters.photoCount(project.photoCount), style: AppTextStyles.labelSmall),
            if (project.shootDate != null) ...[
              const SizedBox(width: 16),
              const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textHint),
              const SizedBox(width: 4),
              Text(Formatters.date(project.shootDate), style: AppTextStyles.labelSmall),
            ],
            if (project.isShared && project.selectedCount > 0) ...[
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${project.selectedCount} selected',
                  style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
              ),
            ],
          ]),
        ]),
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  final ProjectStatus status;
  const _StatusBadge({required this.status});

  Color get _color {
    switch (status) {
      case ProjectStatus.active:    return AppColors.statusActive;
      case ProjectStatus.shared:    return AppColors.statusShared;
      case ProjectStatus.completed: return AppColors.statusCompleted;
      case ProjectStatus.archived:  return AppColors.statusArchived;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: _color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(status.label,
      style: TextStyle(color: _color, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

// ─── Offline banner widget (used in projects list) ───────────────────────────
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    color: AppColors.warning.withOpacity(0.15),
    child: Row(children: [
      const Icon(Icons.wifi_off, size: 16, color: AppColors.warning),
      const SizedBox(width: 8),
      Text('You\'re offline — showing cached data. Uploads disabled.',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning)),
    ]),
  );
}

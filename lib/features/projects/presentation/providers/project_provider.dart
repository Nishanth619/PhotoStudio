import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../../../core/services/offline_cache_service.dart';
import '../../data/repositories/project_repository.dart';
import '../../domain/models/project.dart';
import '../../domain/models/folder.dart';

final projectRepositoryProvider = Provider<ProjectRepository>((ref) => ProjectRepository());

// ── Projects list ─────────────────────────────────────────────────────────────
final projectsProvider = StateNotifierProvider<ProjectsNotifier, AsyncValue<List<Project>>>(
  (ref) => ProjectsNotifier(ref.watch(projectRepositoryProvider)),
);

class ProjectsNotifier extends StateNotifier<AsyncValue<List<Project>>> {
  final ProjectRepository _repo;
  ProjectsNotifier(this._repo) : super(const AsyncValue.loading()) { load(); }

  Future<void> load() async {
    state = const AsyncValue.loading();
    final online = await ConnectivityService.isOnline;
    if (!online) {
      // Fix #6: serve cached data when offline
      final cached = await OfflineCacheService.loadProjects();
      state = AsyncValue.data(cached);
      return;
    }
    try {
      final projects = await _repo.getProjects();
      // Save to cache for next offline session
      await OfflineCacheService.saveProjects(projects);
      state = AsyncValue.data(projects);
    } catch (e, st) {
      // Network error — fall back to cache
      final cached = await OfflineCacheService.loadProjects();
      if (cached.isNotEmpty) {
        state = AsyncValue.data(cached);
      } else {
        state = AsyncValue.error(e, st);
      }
    }
  }

  Future<void> create(Project project) async {
    final created = await _repo.createProject(project);
    state.whenData((list) {
      final updated = [created, ...list];
      state = AsyncValue.data(updated);
      OfflineCacheService.saveProjects(updated);
    });
  }

  Future<void> update(Project project) async {
    final updated = await _repo.updateProject(project);
    state.whenData((list) {
      final newList = list.map((p) => p.id == updated.id ? updated : p).toList();
      state = AsyncValue.data(newList);
      OfflineCacheService.saveProjects(newList);
    });
  }

  Future<void> archive(String projectId) async {
    await _repo.archiveProject(projectId);
    state.whenData((list) {
      final newList = list.where((p) => p.id != projectId).toList();
      state = AsyncValue.data(newList);
      OfflineCacheService.saveProjects(newList);
    });
  }

  Future<Project> duplicate(Project source) async {
    final copy = await _repo.duplicateProject(source);
    state.whenData((list) {
      final updated = [copy, ...list];
      state = AsyncValue.data(updated);
      OfflineCacheService.saveProjects(updated);
    });
    return copy;
  }

  Future<Project> generateShareLink(String projectId) async {
    final updated = await _repo.generateShareLink(projectId);
    state.whenData((list) {
      final newList = list.map((p) => p.id == projectId ? updated : p).toList();
      state = AsyncValue.data(newList);
      OfflineCacheService.saveProjects(newList);
    });
    return updated;
  }
}

// ── Folders ────────────────────────────────────────────────────────────────────
final foldersProvider = StateNotifierProvider.family<FoldersNotifier, AsyncValue<List<Folder>>, String>(
  (ref, projectId) => FoldersNotifier(ref.watch(projectRepositoryProvider), projectId),
);

class FoldersNotifier extends StateNotifier<AsyncValue<List<Folder>>> {
  final ProjectRepository _repo;
  final String projectId;
  FoldersNotifier(this._repo, this.projectId) : super(const AsyncValue.loading()) { load(); }

  Future<void> load() async {
    try {
      final folders = await _repo.getFolders(projectId);
      state = AsyncValue.data(folders);
    } catch (e, st) { state = AsyncValue.error(e, st); }
  }

  Future<void> create(String name) async {
    final count  = state.valueOrNull?.length ?? 0;
    final folder = await _repo.createFolder(projectId: projectId, name: name, sortOrder: count);
    state.whenData((list) => state = AsyncValue.data([...list, folder]));
  }

  Future<void> delete(String folderId) async {
    await _repo.deleteFolder(folderId);
    state.whenData((list) => state = AsyncValue.data(list.where((f) => f.id != folderId).toList()));
  }
}

// ── Also expose getFolders on the repo for use in client gallery ───────────────
extension ProjectRepoFolders on ProjectRepository {
  // Already defined in project_repository.dart
}

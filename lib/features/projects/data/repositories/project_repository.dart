import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/models/project.dart';
import '../../domain/models/folder.dart';

class ProjectRepository {
  final _client = SupabaseService.client;

  // ── Projects ──────────────────────────────────────────────────────────────

  Future<List<Project>> getProjects() async {
    try {
      final photographerId = SupabaseService.currentUserId;
      if (photographerId == null) throw AuthException('User is not authenticated');
      final data = await _client
          .from(AppConstants.projectsTable)
          .select()
          .eq('photographer_id', photographerId)
          .neq('status', 'archived')
          .order('created_at', ascending: false);
      return (data as List).map((m) => Project.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load projects: $e');
    }
  }

  Future<Project> getProject(String projectId) async {
    try {
      final data = await _client
          .from(AppConstants.projectsTable)
          .select()
          .eq('id', projectId)
          .single();
      return Project.fromMap(data);
    } catch (e) {
      throw DatabaseException('Failed to load project: $e');
    }
  }

  Future<Project> createProject(Project project) async {
    try {
      final data = await _client
          .from(AppConstants.projectsTable)
          .insert(project.toInsertMap())
          .select()
          .single();
      return Project.fromMap(data);
    } catch (e) {
      throw DatabaseException('Failed to create project: $e');
    }
  }

  Future<Project> updateProject(Project project) async {
    try {
      final data = await _client
          .from(AppConstants.projectsTable)
          .update({
            'name':                 project.name,
            'shoot_date':           project.shootDate?.toIso8601String().split('T').first,
            'client_name':          project.clientName,
            'client_phone':         project.clientPhone,
            'client_email':         project.clientEmail,
            'selection_limit':      project.selectionLimit,
            'is_download_disabled': project.isDownloadDisabled,
            'is_blocked':           project.isBlocked,
          })
          .eq('id', project.id)
          .select()
          .single();
      return Project.fromMap(data);
    } catch (e) {
      throw DatabaseException('Failed to update project: $e');
    }
  }

  // Fix 1: correct RPC name — call generate_share_link directly
  Future<Project> generateShareLink(String projectId) async {
    try {
      await _client.rpc(
        'generate_share_link',                      // ← fixed: direct function name
        params: {'p_project_id': projectId},
      );
      return await getProject(projectId);           // Reload to get updated share fields
    } catch (e) {
      throw DatabaseException('Failed to generate share link: $e');
    }
  }

  // Fix 2: archive properly deletes all storage files first
  Future<void> archiveProject(String projectId) async {
    try {
      final photographerId = SupabaseService.currentUserId;
      if (photographerId == null) throw AuthException('User is not authenticated');

      // 1. Delete all photos from Supabase Storage
      await StorageService.deleteProjectFolder(
        photographerId: photographerId,
        projectId: projectId,
      );

      // 2. Delete photo records from DB
      await _client
          .from(AppConstants.photosTable)
          .delete()
          .eq('project_id', projectId);

      // 3. Mark project as archived (keeps metadata for reference)
      await _client
          .from(AppConstants.projectsTable)
          .update({'status': 'archived'})
          .eq('id', projectId);
    } catch (e) {
      throw DatabaseException('Failed to archive project: $e');
    }
  }

  Future<Project> duplicateProject(Project source) async {
    try {
      final newProject = Project(
        id: '', photographerId: source.photographerId,
        name: '${source.name} (Copy)',
        shootDate: source.shootDate, status: ProjectStatus.active,
        clientName: source.clientName, clientPhone: source.clientPhone,
        clientEmail: source.clientEmail, selectionLimit: source.selectionLimit,
        isDownloadDisabled: source.isDownloadDisabled, isBlocked: false,
        photoCount: 0, selectedCount: 0,
        createdAt: DateTime.now(), updatedAt: DateTime.now(),
      );
      return await createProject(newProject);
    } catch (e) {
      throw DatabaseException('Failed to duplicate project: $e');
    }
  }

  // ── Folders ───────────────────────────────────────────────────────────────

  Future<List<Folder>> getFolders(String projectId) async {
    try {
      final data = await _client
          .from(AppConstants.foldersTable)
          .select()
          .eq('project_id', projectId)
          .order('sort_order');
      return (data as List).map((m) => Folder.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load folders: $e');
    }
  }

  Future<Folder> createFolder({
    required String projectId,
    required String name,
    required int sortOrder,
  }) async {
    try {
      final data = await _client
          .from(AppConstants.foldersTable)
          .insert({'project_id': projectId, 'name': name, 'sort_order': sortOrder})
          .select()
          .single();
      return Folder.fromMap(data);
    } catch (e) {
      throw DatabaseException('Failed to create folder: $e');
    }
  }

  Future<void> deleteFolder(String folderId) async {
    try {
      await _client.from(AppConstants.foldersTable).delete().eq('id', folderId);
    } catch (e) {
      throw DatabaseException('Failed to delete folder: $e');
    }
  }

  // ── Client access ─────────────────────────────────────────────────────────

  Future<String> verifyPin({required String shareLink, required String pin}) async {
    try {
      final result = await _client.rpc('verify_share_pin', params: {
        'p_share_link': shareLink,
        'p_pin':        pin,
      });
      return result as String;
    } catch (e) {
      throw GalleryException('Invalid PIN or gallery not accessible');
    }
  }

  Future<Project> getProjectByShareLink(String shareLink) async {
    try {
      final data = await _client
          .from(AppConstants.projectsTable)
          .select()
          .eq('share_link', shareLink)
          .eq('is_blocked', false)
          .single();
      return Project.fromMap(data);
    } catch (e) {
      throw GalleryException('Gallery not found or no longer available');
    }
  }
}

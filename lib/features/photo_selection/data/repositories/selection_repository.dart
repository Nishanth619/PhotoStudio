import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/models/selection.dart';

class SelectionRepository {
  final _client = SupabaseService.client;

  Future<List<Selection>> getSelections(String projectId) async {
    try {
      final data = await _client
          .from(AppConstants.selectionsTable)
          .select()
          .eq('project_id', projectId)
          .order('selected_at');
      return (data as List).map((m) => Selection.fromMap(m)).toList();
    } catch (e) {
      throw DatabaseException('Failed to load selections: $e');
    }
  }

  Future<void> toggleSelection({
    required String projectId,
    required String photoId,
    required bool select,
    bool isImportant = false,
  }) async {
    try {
      if (select) {
        await _client.from(AppConstants.selectionsTable).upsert({
          'project_id':  projectId,
          'photo_id':    photoId,
          'is_important': isImportant,
        }, onConflict: 'project_id,photo_id');
        await _client.from(AppConstants.photosTable)
            .update({'is_selected': true}).eq('id', photoId);
      } else {
        await _client.from(AppConstants.selectionsTable)
            .delete()
            .eq('project_id', projectId)
            .eq('photo_id', photoId);
        await _client.from(AppConstants.photosTable)
            .update({'is_selected': false, 'is_important': false}).eq('id', photoId);
      }
    } catch (e) {
      throw DatabaseException('Failed to update selection: $e');
    }
  }

  Future<void> toggleImportant({
    required String projectId,
    required String photoId,
    required bool important,
  }) async {
    try {
      await _client.from(AppConstants.selectionsTable)
          .update({'is_important': important})
          .eq('project_id', projectId)
          .eq('photo_id', photoId);
      await _client.from(AppConstants.photosTable)
          .update({'is_important': important}).eq('id', photoId);
    } catch (e) {
      throw DatabaseException('Failed to update important flag: $e');
    }
  }

  Future<void> clearSelections(String projectId) async {
    try {
      await _client.from(AppConstants.selectionsTable)
          .delete().eq('project_id', projectId);
      await _client.from(AppConstants.photosTable)
          .update({'is_selected': false, 'is_important': false})
          .eq('project_id', projectId);
    } catch (e) {
      throw DatabaseException('Failed to clear selections: $e');
    }
  }

  Future<String> getFilenamesCsv(String projectId) async {
    try {
      // 1. Fetch from the selections table first
      final selData = await _client
          .from(AppConstants.selectionsTable)
          .select('photo_id, is_important')
          .eq('project_id', projectId);

      final selMap = { for (var item in (selData as List)) item['photo_id'] as String : item['is_important'] as bool };
      
      if (selMap.isEmpty) return 'filename,priority\n';

      // 2. Fetch photo filenames
      final photoData = await _client
          .from(AppConstants.photosTable)
          .select('id, filename')
          .eq('project_id', projectId);

      // 3. Match them up
      final List<String> rows = [];
      for (var p in (photoData as List)) {
        final pId = p['id'] as String;
        if (selMap.containsKey(pId)) {
          final flag = selMap[pId]! ? 'important' : 'normal';
          rows.add('${p['filename']},$flag');
        }
      }
      return 'filename,priority\n${rows.join('\n')}';
    } catch (e) {
      throw DatabaseException('Failed to generate filenames: $e');
    }
  }
}
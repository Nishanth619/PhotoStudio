import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/services/supabase_service.dart';
import '../../domain/models/album.dart';

class AlbumRepository {
  final _client = SupabaseService.client;
  static const _table = 'albums';

  Future<Album?> getAlbumByProject(String projectId) async {
    try {
      final data = await _client
          .from(_table).select()
          .eq('project_id', projectId)
          .maybeSingle();
      return data != null ? Album.fromMap(data) : null;
    } catch (e) {
      throw DatabaseException('Failed to load album: $e');
    }
  }

  Future<Album> upsertAlbum(Album album) async {
    try {
      final data = await _client
          .from(_table)
          .upsert(album.toInsertMap(), onConflict: 'project_id')
          .select().single();
      return Album.fromMap(data);
    } catch (e) {
      throw DatabaseException('Failed to save album: $e');
    }
  }
}

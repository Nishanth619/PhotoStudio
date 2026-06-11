import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/selection_repository.dart';
import '../../domain/models/selection.dart';

final selectionRepositoryProvider = Provider<SelectionRepository>((ref) => SelectionRepository());

final selectionsProvider = StateNotifierProvider.family<SelectionsNotifier, AsyncValue<List<Selection>>, String>((ref, projectId) {
  return SelectionsNotifier(ref.watch(selectionRepositoryProvider), projectId);
});

class SelectionsNotifier extends StateNotifier<AsyncValue<List<Selection>>> {
  final SelectionRepository _repo;
  final String projectId;
  SelectionsNotifier(this._repo, this.projectId) : super(const AsyncValue.loading()) { load(); }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final selections = await _repo.getSelections(projectId);
      state = AsyncValue.data(selections);
    } catch (e, st) { state = AsyncValue.error(e, st); }
  }

  bool isSelected(String photoId) =>
      state.valueOrNull?.any((s) => s.photoId == photoId) ?? false;

  bool isImportant(String photoId) =>
      state.valueOrNull?.any((s) => s.photoId == photoId && s.isImportant) ?? false;

  int get selectedCount => state.valueOrNull?.length ?? 0;
  int get importantCount => state.valueOrNull?.where((s) => s.isImportant).length ?? 0;

  Future<void> toggle(String photoId) async {
    final alreadySelected = isSelected(photoId);

    if (alreadySelected) {
      // Optimistic deselect: remove from local state immediately
      state.whenData((list) =>
        state = AsyncValue.data(list.where((s) => s.photoId != photoId).toList()));
    } else {
      // BUG FIX 1: Optimistic select — insert a temporary Selection into local
      // state RIGHT NOW so the checkmark appears instantly without waiting for
      // the network round-trip. The DB write fires concurrently.
      state.whenData((list) {
        final optimistic = Selection(
          id:          'optimistic_$photoId', // temp — replaced after reload
          projectId:   projectId,
          photoId:     photoId,
          isImportant: false,
          selectedAt:  DateTime.now(),
        );
        state = AsyncValue.data([...list, optimistic]);
      });
    }

    try {
      await _repo.toggleSelection(
        projectId: projectId,
        photoId:   photoId,
        select:    !alreadySelected,
      );
      // After DB confirms, reload once to get the real id/selectedAt
      await load();
    } catch (e) {
      // Rollback the optimistic update on network failure
      await load();
      rethrow;
    }
  }

  Future<void> toggleImportant(String photoId) async {
    final important = !isImportant(photoId);
    await _repo.toggleImportant(
      projectId: projectId, photoId: photoId, important: important,
    );
    state.whenData((list) {
      state = AsyncValue.data(list.map((s) =>
        s.photoId == photoId
          ? Selection(id: s.id, projectId: s.projectId, photoId: s.photoId,
              isImportant: important, selectedAt: s.selectedAt)
          : s
      ).toList());
    });
  }

  Future<String> getFilenamesCsv() => _repo.getFilenamesCsv(projectId);
}

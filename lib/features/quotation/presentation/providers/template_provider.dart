/// Riverpod state management for quotation templates.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/template_repository.dart';
import '../../domain/models/quotation_template.dart';

// ── Repository singleton ────────────────────────────────────────────────────
final templateRepositoryProvider = Provider<TemplateRepository>((ref) {
  return TemplateRepository();
});

// ── Templates list ──────────────────────────────────────────────────────────
final templatesProvider =
    StateNotifierProvider<TemplatesNotifier, AsyncValue<List<QuotationTemplate>>>(
  (ref) => TemplatesNotifier(ref.watch(templateRepositoryProvider)),
);

class TemplatesNotifier
    extends StateNotifier<AsyncValue<List<QuotationTemplate>>> {
  final TemplateRepository _repo;

  TemplatesNotifier(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      final list = await _repo.loadAll();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> save(QuotationTemplate template) async {
    await _repo.save(template);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  Future<QuotationTemplate?> getById(String id) => _repo.getById(id);
}

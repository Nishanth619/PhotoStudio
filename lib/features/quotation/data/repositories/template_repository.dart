/// Local JSON file–based persistence for quotation templates.
///
/// Templates are stored in a single `quotation_templates.json` inside the
/// app documents directory. Each template's images live alongside it in a
/// `templates/` subfolder.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/models/quotation_template.dart';

class TemplateRepository {
  static const _fileName = 'quotation_templates.json';
  static const _imageDir = 'templates';

  File? _file;
  Directory? _imgDir;

  // ── Bootstrap ─────────────────────────────────────────────────────────────
  Future<File> _getFile() async {
    if (_file != null) return _file!;
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/$_fileName');
    if (!await _file!.exists()) {
      await _file!.writeAsString('[]');
    }
    return _file!;
  }

  Future<Directory> _getImageDir() async {
    if (_imgDir != null) return _imgDir!;
    final dir = await getApplicationDocumentsDirectory();
    _imgDir = Directory('${dir.path}/$_imageDir');
    if (!await _imgDir!.exists()) {
      await _imgDir!.create(recursive: true);
    }
    return _imgDir!;
  }

  // ── CRUD ──────────────────────────────────────────────────────────────────
  Future<List<QuotationTemplate>> loadAll() async {
    try {
      final f = await _getFile();
      final raw = await f.readAsString();
      return QuotationTemplate.listFromJson(raw);
    } catch (_) {
      return [];
    }
  }

  Future<QuotationTemplate?> getById(String id) async {
    final all = await loadAll();
    try {
      return all.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(QuotationTemplate template) async {
    final all = await loadAll();
    final idx = all.indexWhere((t) => t.id == template.id);
    if (idx >= 0) {
      all[idx] = template;
    } else {
      all.add(template);
    }
    await _write(all);
  }

  Future<void> delete(String id) async {
    final all = await loadAll();
    all.removeWhere((t) => t.id == id);
    await _write(all);
    // Optionally clean up images
    await _deleteImageDir(id);
  }

  Future<void> _write(List<QuotationTemplate> list) async {
    final f = await _getFile();
    await f.writeAsString(QuotationTemplate.listToJson(list));
  }

  // ── Image helpers ─────────────────────────────────────────────────────────
  /// Copies a picked image into stable app storage, returns new path.
  Future<String> storeImage(String templateId, String sourceFilePath,
      String slot) async {
    final dir = await _getImageDir();
    final subDir = Directory('${dir.path}/$templateId');
    if (!await subDir.exists()) await subDir.create(recursive: true);
    final ext = sourceFilePath.split('.').last;
    final dest = File('${subDir.path}/${slot}.$ext');
    await File(sourceFilePath).copy(dest.path);
    return dest.path;
  }

  Future<void> _deleteImageDir(String templateId) async {
    final dir = await _getImageDir();
    final subDir = Directory('${dir.path}/$templateId');
    if (await subDir.exists()) {
      await subDir.delete(recursive: true);
    }
  }
}

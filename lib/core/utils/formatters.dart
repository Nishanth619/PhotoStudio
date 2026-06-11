import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static String date(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('d MMM yyyy').format(dt);
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('d MMM yyyy, h:mm a').format(dt);
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String photoCount(int count) => '$count ${count == 1 ? 'photo' : 'photos'}';

  static String selectionCount(int selected, int? limit) {
    if (limit == null || limit == 0) return '$selected selected';
    return '$selected / $limit selected';
  }
}

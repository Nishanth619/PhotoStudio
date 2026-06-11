import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

/// Computes the SHA-1 hex digest of [filePath] on a **background isolate**,
/// keeping the main UI thread completely free during the heavy math.
///
/// Usage:
/// ```dart
/// final sha1Hex = await computeSha1InBackground(file.path);
/// ```
///
/// Why this is isolate-safe:
///   • [filePath] is a plain [String]  — fully transferable across isolates.
///   • The `crypto` package is pure Dart — no platform channels, no FFI.
///   • The return value is a plain [String] — no complex objects to marshal.
Future<String> computeSha1InBackground(String filePath) {
  return Isolate.run(() async {
    final file   = File(filePath);
    final digest = await sha1.bind(file.openRead()).first;
    return digest.toString(); // e.g. "aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d"
  });
}

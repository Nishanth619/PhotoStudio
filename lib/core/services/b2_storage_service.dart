import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../errors/app_exceptions.dart' as app_exceptions;
import '../utils/isolate_sha1.dart';

// ── Phase 1: private exception so retry logic can inspect HTTP status ────────
class _B2HttpException implements Exception {
  final int    statusCode;
  final String message;
  const _B2HttpException(this.statusCode, this.message);
  @override
  String toString() => '_B2HttpException($statusCode): $message';
}

/// Handles all Backblaze B2 storage operations for photo files.
///
/// UPLOAD:  Flutter → B2 Native API  (direct, streamed, authenticated)
/// DELIVER: Client  → Cloudflare Worker → B2  (cached, free egress)
/// STORE:   Cloudflare CDN URLs only → saved to Supabase DB
///
/// Path structure:
///   {photographerId}/{projectId}/originals/{photoId}.{ext}
///   {photographerId}/{projectId}/previews/{photoId}.{ext}
///   {photographerId}/{projectId}/thumbs/{photoId}.{ext}
class B2StorageService {
  B2StorageService._();

  // Dio for management API calls (auth, get_upload_url, delete, list)
  static final _dio        = Dio();
  // http.Client for streamed binary uploads (Phase 1)
  static final _httpClient = http.Client();

  // ── Config (lazily read from dotenv at call time) ─────────────────────
  static String get _keyId       => dotenv.env['B2_KEY_ID']             ?? '';
  static String get _appKey      => dotenv.env['B2_APP_KEY']            ?? '';
  static String get _bucketId    => dotenv.env['B2_BUCKET_ID']          ?? '';
  static String get _cfWorkerUrl => dotenv.env['CLOUDFLARE_WORKER_URL'] ?? '';

  static const _authEndpoint =
      'https://api.backblazeb2.com/b2api/v3/b2_authorize_account';

  // ── Auth token cache (B2 tokens last 24 h) ───────────────────────────
  static String?   _authToken;
  static String?   _apiUrl;
  static DateTime? _authExpiry;

  // ─────────────────────────────────────────────────────────────────────
  // Auth
  // ─────────────────────────────────────────────────────────────────────

  /// Authenticates with B2 and caches the token for 23 h.
  /// Use [forceRefresh] = true to re-auth after a mid-session 401.
  static Future<void> _ensureAuth({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _authToken != null &&
        _apiUrl    != null &&
        _authExpiry != null &&
        DateTime.now().isBefore(_authExpiry!)) {
      return;
    }
    final credentials = base64Encode(utf8.encode('$_keyId:$_appKey'));
    final response = await _dio.get(
      _authEndpoint,
      options: Options(headers: {'Authorization': 'Basic $credentials'}),
    );
    final data = response.data as Map<String, dynamic>;
    _authToken = data['authorizationToken'] as String;

    // Handle both B2 API v2 (flat apiUrl) and v3 (nested apiInfo.storageApi.apiUrl)
    final storageApi =
        (data['apiInfo'] as Map<String, dynamic>?)?['storageApi']
            as Map<String, dynamic>?;
    _apiUrl = (storageApi?['apiUrl'] as String?) ??
        (data['apiUrl'] as String?);

    _authExpiry = DateTime.now().add(const Duration(hours: 23));
  }

  // ─────────────────────────────────────────────────────────────────────
  // Upload URL
  // ─────────────────────────────────────────────────────────────────────

  /// Gets a one-time B2 upload URL.
  /// B2 upload URLs are per-connection — always fetch a fresh one per file.
  static Future<({String uploadUrl, String token})> _getUploadUrl() async {
    await _ensureAuth();
    final response = await _dio.post(
      '$_apiUrl/b2api/v3/b2_get_upload_url',
      data: {'bucketId': _bucketId},
      options: Options(headers: {'Authorization': _authToken}),
    );
    final data = response.data as Map<String, dynamic>;
    return (
      uploadUrl: data['uploadUrl'] as String,
      token:     data['authorizationToken'] as String,
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Phase 1: Streaming Upload (no full-file buffer in memory)
  // ─────────────────────────────────────────────────────────────────────

  /// Uploads a single file to B2 using:
  /// - Streaming SHA1  (file.openRead() → crypto hasher → no RAM spike)
  /// - StreamedRequest (file.openRead() → HTTP sink → no RAM spike)
  ///
  /// [onSendProgress] receives real byte counts for smooth progress bars.
  static Future<void> _uploadFile({
    required File   file,
    required String b2Path,
    required String mimeType,
    required String uploadUrl,
    required String uploadToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    // ── SHA1 on a background isolate (keeps the UI thread free) ────────────
    // computeSha1InBackground() spawns a fresh Dart isolate, streams the file
    // through the pure-Dart crypto hasher, and returns the hex digest.
    // The main thread is completely unblocked during the heavy math.
    final sha1Hex = await computeSha1InBackground(file.path);

    final encodedName = b2Path.split('/').map(Uri.encodeComponent).join('/');
    final fileLength  = await file.length();

    // ── StreamedRequest — headers first, then body as a live stream ───────
    final request = http.StreamedRequest('POST', Uri.parse(uploadUrl))
      ..headers.addAll({
        'Authorization':      uploadToken,
        'X-Bz-File-Name':    encodedName,
        'Content-Type':       mimeType,
        'Content-Length':     fileLength.toString(),
        'X-Bz-Content-Sha1': sha1Hex,
      })
      ..contentLength = fileLength;

    // Start the network request (returns immediately, body awaited later)
    final responseFuture = _httpClient.send(request);

    // ── Pipe file → request sink with UI-throttled progress reporting ──────
    // The upload data flows at full speed. The [onSendProgress] callback is
    // forwarded to the UI at most once every [AppConstants.progressThrottleMs]
    // milliseconds to prevent render-thread overload (the "UI Rebuild Spam" fix).
    int bytesSent    = 0;
    DateTime lastEmit = DateTime.fromMillisecondsSinceEpoch(0);

    await for (final chunk in file.openRead()) {
      request.sink.add(chunk);
      bytesSent += chunk.length;

      if (onSendProgress != null) {
        final now     = DateTime.now();
        final isFinal = bytesSent >= fileLength;
        if (isFinal ||
            now.difference(lastEmit).inMilliseconds >=
                AppConstants.progressThrottleMs) {
          lastEmit = now;
          onSendProgress(bytesSent, fileLength);
        }
      }
    }
    await request.sink.close();

    // Await the server response
    final response = await responseFuture;
    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw _B2HttpException(response.statusCode,
          'B2 rejected upload for $b2Path: $body');
    }
    // Drain any remaining response bytes to free the connection
    await response.stream.drain<void>();
  }

  // ─────────────────────────────────────────────────────────────────────
  // Upload with auto-retry (handles 401, 503, 408)
  // ─────────────────────────────────────────────────────────────────────

  /// Wraps [_uploadFile] with intelligent retry logic.
  ///
  /// - 401 → force re-auth, get fresh upload URL, retry
  /// - 503 / 408 → get fresh upload URL, retry (B2 service unavailable)
  /// - Other status (400, 404 …) → fail immediately, no retry
  static Future<void> _uploadWithRetry({
    required File   file,
    required String b2Path,
    required String mimeType,
    void Function(int sent, int total)? onSendProgress,
    int maxRetries = 2,
  }) async {
    Exception? lastError;

    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final up = await _getUploadUrl();
        await _uploadFile(
          file:           file,
          b2Path:         b2Path,
          mimeType:       mimeType,
          uploadUrl:      up.uploadUrl,
          uploadToken:    up.token,
          onSendProgress: onSendProgress,
        );
        return; // ✅ success

      } on _B2HttpException catch (e) {
        lastError = e;
        if (e.statusCode == 401) {
          await _ensureAuth(forceRefresh: true);
          continue;
        }
        if (e.statusCode == 503 || e.statusCode == 408) {
          continue; // Get fresh upload URL on next iteration
        }
        rethrow; // Non-retriable HTTP error
      } on DioException catch (e) {
        lastError = e;
        final status = e.response?.statusCode;
        if (status == 401) { await _ensureAuth(forceRefresh: true); continue; }
        if (status == 503 || status == 408) continue;
        rethrow;
      }
    }

    throw lastError ??
        app_exceptions.StorageException('Upload failed after $maxRetries retries: $b2Path');
  }

  // ─────────────────────────────────────────────────────────────────────
  // Delete helpers
  // ─────────────────────────────────────────────────────────────────────

  static Future<void> _deleteByPath(String b2Path) async {
    await _ensureAuth();
    try {
      final listResp = await _dio.post(
        '$_apiUrl/b2api/v3/b2_list_file_versions',
        data: {
          'bucketId':      _bucketId,
          'startFileName': b2Path,
          'prefix':        b2Path,
          'maxFileCount':  1,
        },
        options: Options(headers: {'Authorization': _authToken}),
      );
      final files = (listResp.data['files'] as List?) ?? [];
      if (files.isEmpty) return;
      final fileId   = files.first['fileId']   as String;
      final fileName = files.first['fileName'] as String;
      await _dio.post(
        '$_apiUrl/b2api/v3/b2_delete_file_version',
        data: {'fileId': fileId, 'fileName': fileName},
        options: Options(headers: {'Authorization': _authToken}),
      );
    } catch (_) { /* best-effort */ }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Phase 2 + Phase 3: Sequential compress → Parallel upload
  // ─────────────────────────────────────────────────────────────────────

  /// Phase 2 NOTE: FlutterImageCompress uses platform channels (native
  /// Android/iOS code). Platform channels CANNOT run in Isolate.run().
  /// The correct approach is sequential compression on the main isolate —
  /// native compression already executes off the main thread internally.
  /// Sequential (not concurrent) compression prevents CPU spikes.
  ///
  /// Phase 3: After compression, all 3 variants upload CONCURRENTLY via
  /// Future.wait to maximise bandwidth utilisation.
  static Future<Map<String, String>> uploadPhoto({
    required File   file,
    required String photographerId,
    required String projectId,
    required String photoId,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final ext     = path.extension(file.path).toLowerCase().replaceAll('.', '');
      final fileExt = (ext == 'jpg' || ext == 'jpeg') ? 'jpg' : ext;
      final mime    = 'image/${fileExt == 'jpg' ? 'jpeg' : fileExt}';

      final originalPath = '$photographerId/$projectId/${AppConstants.originalsPath}/$photoId.$fileExt';
      final previewPath  = '$photographerId/$projectId/${AppConstants.previewsPath}/$photoId.$fileExt';
      final thumbPath    = '$photographerId/$projectId/${AppConstants.thumbsPath}/$photoId.$fileExt';

      final tmpDir = await getTemporaryDirectory();

      // ── Phase 2: Sequential compression (prevents CPU spike) ─────────
      // Step A: preview first, wait for it to fully finish
      final previewXFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        '${tmpDir.path}/${photoId}_preview.$fileExt',
        minWidth: 1200, minHeight: 1,
        quality: AppConstants.previewQuality,
      );
      if (previewXFile == null) throw Exception('Preview compression returned null');

      // Step B: thumbnail second, only after preview is completely done
      final thumbXFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        '${tmpDir.path}/${photoId}_thumb.$fileExt',
        minWidth: 400, minHeight: 1,
        quality: AppConstants.thumbQuality,
      );
      if (thumbXFile == null) throw Exception('Thumbnail compression returned null');

      onProgress?.call(0.10); // 10% = compression done

      // ── Phase 3: Parallel upload — progress aggregated by real bytes ──
      // Mutable accumulators (safe: Dart async is single-threaded)
      int sentO = 0, totalO = 0;
      int sentP = 0, totalP = 0;
      int sentT = 0, totalT = 0;

      void emitProgress() {
        final totalBytes = totalO + totalP + totalT;
        if (totalBytes == 0) return;
        final uploadFraction = (sentO + sentP + sentT) / totalBytes;
        // Upload band: 10% → 100%
        onProgress?.call(0.10 + 0.90 * uploadFraction);
      }

      // Phase 3 Step C: fire all 3 uploads at the same time
      await Future.wait([
        _uploadWithRetry(
          file:     file,
          b2Path:   originalPath,
          mimeType: mime,
          onSendProgress: (sent, total) {
            sentO = sent; totalO = total; emitProgress();
          },
        ),
        _uploadWithRetry(
          file:     File(previewXFile.path),
          b2Path:   previewPath,
          mimeType: mime,
          onSendProgress: (sent, total) {
            sentP = sent; totalP = total; emitProgress();
          },
        ),
        _uploadWithRetry(
          file:     File(thumbXFile.path),
          b2Path:   thumbPath,
          mimeType: mime,
          onSendProgress: (sent, total) {
            sentT = sent; totalT = total; emitProgress();
          },
        ),
      ]);

      // ── Cleanup temp files ────────────────────────────────────────────
      await File(previewXFile.path).delete();
      await File(thumbXFile.path).delete();

      onProgress?.call(1.00);

      // ── Return Cloudflare Worker CDN URLs → stored in Supabase DB ─────
      return {
        'original_url':  '$_cfWorkerUrl/$originalPath',
        'preview_url':   '$_cfWorkerUrl/$previewPath',
        'thumbnail_url': '$_cfWorkerUrl/$thumbPath',
      };
    } on app_exceptions.StorageException {
      rethrow;
    } catch (e) {
      throw app_exceptions.StorageException('B2 upload failed: $e');
    }
  }

  /// Delete a photo and all its variants from B2.
  static Future<void> deletePhoto({
    required String photographerId,
    required String projectId,
    required String photoId,
    String ext = 'jpg',
  }) async {
    final paths = [
      '$photographerId/$projectId/${AppConstants.originalsPath}/$photoId.$ext',
      '$photographerId/$projectId/${AppConstants.previewsPath}/$photoId.$ext',
      '$photographerId/$projectId/${AppConstants.thumbsPath}/$photoId.$ext',
    ];
    for (final p in paths) {
      await _deleteByPath(p);
    }
  }

  /// Delete every file in a project folder from B2. Paginates automatically.
  static Future<void> deleteProjectFolder({
    required String photographerId,
    required String projectId,
  }) async {
    await _ensureAuth();
    final prefix = '$photographerId/$projectId/';
    String? cursor;
    bool    hasMore = true;

    while (hasMore) {
      final resp = await _dio.post(
        '$_apiUrl/b2api/v3/b2_list_file_versions',
        data: {
          'bucketId':     _bucketId,
          'prefix':       prefix,
          'maxFileCount': 100,
          if (cursor != null) 'startFileName': cursor,
        },
        options: Options(headers: {'Authorization': _authToken}),
      );

      final data  = resp.data as Map<String, dynamic>;
      final files = (data['files'] as List?) ?? [];

      await Future.wait(files.map((f) async {
        try {
          await _dio.post(
            '$_apiUrl/b2api/v3/b2_delete_file_version',
            data: {'fileId': f['fileId'], 'fileName': f['fileName']},
            options: Options(headers: {'Authorization': _authToken}),
          );
        } catch (_) { /* best-effort */ }
      }));

      final next = data['nextFileName'] as String?;
      hasMore = next != null && files.isNotEmpty;
      cursor  = next;
    }
  }
}

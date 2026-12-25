import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/media_models.dart';
import 'mongo_api_service.dart';

class MediaApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const MediaApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => message;
}

/// Client des endpoints média cloud. Ne contient aucun identifiant ni secret
/// Backblaze : uniquement l'API FastAPI protégée par la session Sport Energy.
class MediaPlaybackService {
  static String absoluteUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final normalized = path.startsWith('/') ? path : '/$path';
    if (normalized.startsWith('/api/')) {
      return '${MongoApiService.baseUrl}$normalized';
    }
    return MongoApiService.uri(normalized).toString();
  }

  static MediaApiException _mapError(Object error) {
    if (error is MongoApiException) {
      return MediaApiException(error.message, statusCode: error.statusCode);
    }
    return MediaApiException(error.toString());
  }

  static Future<List<CloudMediaCatalogItem>> listCatalog({
    String? q,
    String? category,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final query = <String, String>{
        'limit': '$limit',
        'offset': '$offset',
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (category != null && category.trim().isNotEmpty)
          'category': category.trim(),
      };
      final data = await MongoApiService.getJson(
        '/media/exercises',
        query: query,
        auth: true,
      );
      return (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) =>
              CloudMediaCatalogItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaCatalogItem> getDetail(String identifier) async {
    return getDetailWithPlayback(identifier).then((value) => value.$1);
  }

  static Future<(CloudMediaCatalogItem, CloudMediaPlayback?)>
      getDetailWithPlayback(String identifier) async {
    try {
      final data = await MongoApiService.getJson(
        '/media/exercises/${Uri.encodeComponent(identifier)}',
        auth: true,
      );
      final item = CloudMediaCatalogItem.fromJson(data);
      CloudMediaPlayback? playback;
      try {
        playback = await getPlayback(identifier);
      } catch (_) {
        playback = null;
      }
      return (item, playback);
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaPlayback> getPlayback(
    String identifier, {
    String quality = 'auto',
    String network = 'unknown',
    int? ttl,
  }) async {
    try {
      final data = await MongoApiService.getJson(
        '/media/exercises/${Uri.encodeComponent(identifier)}/playback',
        query: {
          'quality': quality,
          'network': network,
          if (ttl != null) 'ttl': '$ttl',
        },
        auth: true,
      );
      return CloudMediaPlayback.fromJson(data);
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<Uint8List> getThumbnailBytes(String identifier) async {
    try {
      final bytes = await MongoApiService.getBytes(
        '/media/exercises/${Uri.encodeComponent(identifier)}/thumbnail',
        auth: true,
      );
      return Uint8List.fromList(bytes);
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaManifest> getManifest({DateTime? since}) async {
    try {
      final data = await MongoApiService.getJson(
        '/media/cache/manifest',
        query: {
          if (since != null) 'since': since.toUtc().toIso8601String(),
        },
        auth: true,
      );
      return CloudMediaManifest.fromJson(data);
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaDashboardStats> adminDashboard() async {
    try {
      final data = await MongoApiService.getJson(
        '/admin/media/dashboard',
        auth: true,
      );
      return CloudMediaDashboardStats.fromJson(data);
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<List<CloudMediaAdminRecord>> adminList({
    String? category,
    String? creator,
    String? rightsStatus,
    String? mediaType,
    String? uploadStatus,
    String? verificationStatus,
    String? q,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final query = <String, String>{
        'limit': '$limit',
        'offset': '$offset',
        if (category != null && category.isNotEmpty) 'category': category,
        if (creator != null && creator.isNotEmpty) 'creator': creator,
        if (rightsStatus != null && rightsStatus.isNotEmpty)
          'rightsStatus': rightsStatus,
        if (mediaType != null && mediaType.isNotEmpty) 'mediaType': mediaType,
        if (uploadStatus != null && uploadStatus.isNotEmpty)
          'uploadStatus': uploadStatus,
        if (verificationStatus != null && verificationStatus.isNotEmpty)
          'verificationStatus': verificationStatus,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      };
      final data = await MongoApiService.getJson(
        '/admin/media',
        query: query,
        auth: true,
      );
      return (data['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) =>
              CloudMediaAdminRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaAdminRecord> adminCreate(
    Map<String, dynamic> payload,
  ) async {
    try {
      final data = await MongoApiService.postJson(
        '/admin/media',
        payload,
        auth: true,
      );
      final record = data['record'];
      return CloudMediaAdminRecord.fromJson(
        Map<String, dynamic>.from(record as Map),
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaAdminRecord> adminUpdate(
    String identifier,
    Map<String, dynamic> payload,
  ) async {
    try {
      final data = await MongoApiService.putJson(
        '/admin/media/${Uri.encodeComponent(identifier)}',
        payload,
      );
      final record = data['record'];
      return CloudMediaAdminRecord.fromJson(
        Map<String, dynamic>.from(record as Map),
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaAdminRecord> adminRecordRights(
    String identifier,
    Map<String, dynamic> payload,
  ) async {
    try {
      final data = await MongoApiService.postJson(
        '/admin/media/${Uri.encodeComponent(identifier)}/rights',
        payload,
        auth: true,
      );
      final record = data['record'];
      return CloudMediaAdminRecord.fromJson(
        Map<String, dynamic>.from(record as Map),
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaAdminRecord> adminApprove(
    String identifier, {
    bool approve = true,
    String? evidenceReference,
    String? notes,
  }) async {
    try {
      final data = await MongoApiService.postJson(
        '/admin/media/${Uri.encodeComponent(identifier)}/approve',
        {
          'approve': approve,
          if (evidenceReference != null && evidenceReference.isNotEmpty)
            'evidenceReference': evidenceReference,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
        auth: true,
      );
      final record = data['record'];
      return CloudMediaAdminRecord.fromJson(
        Map<String, dynamic>.from(record as Map),
      );
    } catch (error) {
      throw _mapError(error);
    }
  }

  /// Compteurs du rapport d'import Pinterest, avec libellé d'affichage.
  /// Les clés correspondent **exactement** à la réponse FastAPI de
  /// `POST /api/admin/media/import/pinterest` (métadonnées seules ; aucun
  /// téléchargement ni téléversement de média).
  static const List<List<String>> pinterestImportMetrics = [
    ['totalCandidates', 'Candidats'],
    ['pendingVerification', 'À vérifier'],
    ['pendingPermissions', 'Permission requise'],
    ['authorizedCandidates', 'Autorisés'],
    ['createdRecords', 'Créés'],
    ['mediaDownloaded', 'Téléchargés'],
    ['mediaUploaded', 'Téléversés'],
  ];

  static Future<Map<String, dynamic>> adminImportPinterest({
    bool dryRun = true,
  }) async {
    try {
      return await MongoApiService.postJson(
        '/admin/media/import/pinterest',
        const {},
        auth: true,
        query: {'dry_run': dryRun ? 'true' : 'false'},
      ).timeout(const Duration(seconds: 45));
    } catch (error) {
      throw _mapError(error);
    }
  }

  static Future<CloudMediaAdminRecord> adminUpload(
    String identifier, {
    required List<int> fileBytes,
    required String fileName,
    List<int>? thumbnailBytes,
    String? thumbnailName,
    String quality = '720p',
  }) async {
    final client = http.Client();
    try {
      Future<http.Response> attempt() async {
        final request = http.MultipartRequest(
          'POST',
          MongoApiService.uri(
            '/admin/media/${Uri.encodeComponent(identifier)}/upload',
          ),
        );
        final token = MongoApiService.token;
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.fields['quality'] = quality;
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: _safeName(fileName),
        ));
        if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
          request.files.add(http.MultipartFile.fromBytes(
            'thumbnail',
            thumbnailBytes,
            filename: _safeName(thumbnailName ?? 'thumbnail.webp'),
          ));
        }
        final streamed =
            await client.send(request).timeout(const Duration(seconds: 90));
        return http.Response.fromStream(streamed);
      }

      var response = await attempt();
      if (response.statusCode == 401 && MongoApiService.hasRefreshToken) {
        if (await MongoApiService.tryRefreshSession()) {
          response = await attempt();
        }
      }
      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(
              jsonDecode(utf8.decode(response.bodyBytes)) as Map);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw MediaApiException(
          (decoded['error'] ?? 'Téléversement refusé (${response.statusCode}).')
              .toString(),
          statusCode: response.statusCode,
          code: decoded['code']?.toString(),
        );
      }
      return CloudMediaAdminRecord.fromJson(
        Map<String, dynamic>.from(decoded['record'] as Map),
      );
    } on MediaApiException {
      rethrow;
    } catch (error) {
      throw _mapError(error);
    } finally {
      client.close();
    }
  }

  static String _safeName(String value) {
    final base = value.replaceAll('\\', '/').split('/').last;
    final cleaned = base.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return cleaned.isEmpty ? 'media.mp4' : cleaned;
  }
}

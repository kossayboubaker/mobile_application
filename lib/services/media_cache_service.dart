import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/media_models.dart';
import 'connectivity_service.dart';

enum MediaCacheMode { streaming, partial, fullOffline }

class MediaCacheException implements Exception {
  final String message;
  final String code;
  const MediaCacheException(this.code, this.message);
  @override
  String toString() => message;
}

class MediaCacheEntry {
  final String cacheKey;
  final String mediaId;
  final int version;
  final String quality;
  final MediaCacheMode mode;
  final String path;
  final int sizeBytes;
  final int downloadedBytes;
  final String? expectedSha256;
  final bool complete;
  final bool pinnedOffline;
  final String mimeType;
  final int createdAtMs;
  final int lastAccessMs;

  const MediaCacheEntry({
    required this.cacheKey,
    required this.mediaId,
    required this.version,
    required this.quality,
    required this.mode,
    required this.path,
    required this.sizeBytes,
    required this.downloadedBytes,
    this.expectedSha256,
    required this.complete,
    required this.pinnedOffline,
    required this.mimeType,
    required this.createdAtMs,
    required this.lastAccessMs,
  });

  Map<String, dynamic> toJson() => {
        'cacheKey': cacheKey,
        'mediaId': mediaId,
        'version': version,
        'quality': quality,
        'mode': mode.name,
        'path': path,
        'sizeBytes': sizeBytes,
        'downloadedBytes': downloadedBytes,
        'expectedSha256': expectedSha256,
        'complete': complete,
        'pinnedOffline': pinnedOffline,
        'mimeType': mimeType,
        'createdAtMs': createdAtMs,
        'lastAccessMs': lastAccessMs,
      };

  static MediaCacheEntry? fromJson(Map<String, dynamic> json) {
    try {
      return MediaCacheEntry(
        cacheKey: json['cacheKey'].toString(),
        mediaId: (json['mediaId'] ?? '').toString(),
        version: (json['version'] as num?)?.toInt() ?? 1,
        quality: (json['quality'] ?? '720p').toString(),
        mode: MediaCacheMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => MediaCacheMode.streaming,
        ),
        path: json['path'].toString(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
        expectedSha256: json['expectedSha256']?.toString(),
        complete: json['complete'] == true,
        pinnedOffline: json['pinnedOffline'] == true,
        mimeType: (json['mimeType'] ?? 'video/mp4').toString(),
        createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
        lastAccessMs: (json['lastAccessMs'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  MediaCacheEntry copyWith({
    String? path,
    MediaCacheMode? mode,
    int? sizeBytes,
    int? downloadedBytes,
    bool? complete,
    bool? pinnedOffline,
    int? lastAccessMs,
    String? expectedSha256,
  }) {
    return MediaCacheEntry(
      cacheKey: cacheKey,
      mediaId: mediaId,
      version: version,
      quality: quality,
      mode: mode ?? this.mode,
      path: path ?? this.path,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      expectedSha256: expectedSha256 ?? this.expectedSha256,
      complete: complete ?? this.complete,
      pinnedOffline: pinnedOffline ?? this.pinnedOffline,
      mimeType: mimeType,
      createdAtMs: createdAtMs,
      lastAccessMs: lastAccessMs ?? this.lastAccessMs,
    );
  }
}

class MediaCacheStats {
  final int mediaBytes;
  final int mediaBudgetBytes;
  final int thumbnailBytes;
  final int thumbnailBudgetBytes;
  final int entryCount;
  final int pinnedCount;
  final int completeOfflineCount;

  const MediaCacheStats({
    required this.mediaBytes,
    required this.mediaBudgetBytes,
    required this.thumbnailBytes,
    required this.thumbnailBudgetBytes,
    required this.entryCount,
    required this.pinnedCount,
    required this.completeOfflineCount,
  });

  double get mediaUsageRatio =>
      mediaBudgetBytes <= 0 ? 0 : mediaBytes / mediaBudgetBytes;
}

class _ThumbEntry {
  final String cacheKey;
  final String path;
  final int sizeBytes;
  final String? sha256;
  int lastAccessMs;

  _ThumbEntry({
    required this.cacheKey,
    required this.path,
    required this.sizeBytes,
    this.sha256,
    required this.lastAccessMs,
  });

  Map<String, dynamic> toJson() => {
        'cacheKey': cacheKey,
        'path': path,
        'sizeBytes': sizeBytes,
        'sha256': sha256,
        'lastAccessMs': lastAccessMs,
      };

  static _ThumbEntry? fromJson(Map<String, dynamic> json) {
    try {
      return _ThumbEntry(
        cacheKey: json['cacheKey'].toString(),
        path: json['path'].toString(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        sha256: json['sha256']?.toString(),
        lastAccessMs: (json['lastAccessMs'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Cache média intelligent et versionné.
///
/// - Budget vidéo : 500 Mo par défaut, nettoyage déclenché à 80 % de l'usage
///   avec éviction LRU jusqu'à 70 %.
/// - Les téléchargements hors ligne épinglés et les clés protégées (lecture en
///   cours) ne sont jamais évincés.
/// - Les miniatures possèdent leur propre budget et leur propre index.
/// - Aucun préchargement automatique en données mobiles : les téléchargements
///   complets exigent une licence (`offlineDownloadAllowed`) et un réseau non
///   facturé (Wi-Fi/Ethernet) sauf autorisation explicite.
class MediaCacheService {
  static const int defaultMaxMediaBytes = 500 * 1024 * 1024;
  static const int defaultMaxThumbnailBytes = 50 * 1024 * 1024;
  static const double cleanupThresholdRatio = 0.80;
  static const double evictionTargetRatio = 0.70;
  static const int _indexVersion = 1;

  MediaCacheService({
    Directory? rootDirectory,
    this.maxMediaBytes = defaultMaxMediaBytes,
    this.maxThumbnailBytes = defaultMaxThumbnailBytes,
  }) : _injectedRoot = rootDirectory;

  static final MediaCacheService instance = MediaCacheService();

  final Directory? _injectedRoot;
  final int maxMediaBytes;
  final int maxThumbnailBytes;

  String? _rootPath;
  String? _mediaDir;
  String? _thumbDir;
  final Map<String, MediaCacheEntry> _entries = {};
  final Map<String, _ThumbEntry> _thumbs = {};
  final Map<String, int> _resumePositions = {};
  bool _wifiPrefetchEnabled = false;
  Future<void>? _initFuture;
  Future<void> _lock = Future<void>.value();

  bool get isInitialized => _rootPath != null;
  String? get rootPath => _rootPath;
  bool get wifiPrefetchEnabled => _wifiPrefetchEnabled;

  Future<T> _guard<T>(Future<T> Function() action) {
    final previous = _lock;
    final completer = Completer<void>();
    _lock = completer.future;
    return previous.then((_) => action()).whenComplete(completer.complete);
  }

  Future<void> initialize() {
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initialize();
    _initFuture = future;
    return future;
  }

  Future<void> _initialize() async {
    final root = _injectedRoot ?? await _getDefaultRoot();
    await root.create(recursive: true);
    _rootPath = root.path;
    _mediaDir = '${root.path}${Platform.pathSeparator}media';
    _thumbDir = '${root.path}${Platform.pathSeparator}thumbnails';
    await Directory(_mediaDir!).create(recursive: true);
    await Directory(_thumbDir!).create(recursive: true);
    await _loadIndex();
    await _loadThumbIndex();
    await _loadResumePositions();
    await _removeOrphans();
  }

  Future<Directory> _getDefaultRoot() async {
    final base = await getTemporaryDirectory();
    return Directory('${base.path}${Platform.pathSeparator}sport_energy_media');
  }

  Future<void> _loadIndex() async {
    _entries.clear();
    final file = File('${_rootPath!}${Platform.pathSeparator}index.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString());
      final raw = data is Map ? data['entries'] : null;
      if (raw is Map) {
        for (final value in raw.values) {
          if (value is Map) {
            final entry =
                MediaCacheEntry.fromJson(Map<String, dynamic>.from(value));
            if (entry != null) _entries[entry.cacheKey] = entry;
          }
        }
      }
      if (data is Map && data['wifiPrefetchEnabled'] == true) {
        _wifiPrefetchEnabled = true;
      }
    } catch (_) {
      _entries.clear();
    }
  }

  Future<void> _loadThumbIndex() async {
    _thumbs.clear();
    final file = File('${_rootPath!}${Platform.pathSeparator}thumbnails.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString());
      final raw = data is Map ? data['entries'] : null;
      if (raw is Map) {
        for (final value in raw.values) {
          if (value is Map) {
            final entry =
                _ThumbEntry.fromJson(Map<String, dynamic>.from(value));
            if (entry != null) _thumbs[entry.cacheKey] = entry;
          }
        }
      }
    } catch (_) {
      _thumbs.clear();
    }
  }

  Future<void> _loadResumePositions() async {
    _resumePositions.clear();
    final file = File('${_rootPath!}${Platform.pathSeparator}resume.json');
    if (!await file.exists()) return;
    try {
      final data = jsonDecode(await file.readAsString());
      if (data is Map) {
        for (final entry in data.entries) {
          final value = entry.value;
          if (value is num) {
            _resumePositions[entry.key.toString()] = value.toInt();
          }
        }
      }
    } catch (_) {
      _resumePositions.clear();
    }
  }

  Future<void> _removeOrphans() async {
    var changed = false;
    final knownPaths = _entries.values
        .map((e) => _normalize(e.path))
        .toSet();
    final mediaDirectory = Directory(_mediaDir!);
    await for (final entity in mediaDirectory.list()) {
      if (entity is! File) continue;
      final normalized = _normalize(entity.path);
      if (!knownPaths.contains(normalized)) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
    final entriesToRemove = <String>[];
    for (final entry in _entries.entries) {
      final file = File(entry.value.path);
      if (!await file.exists()) {
        entriesToRemove.add(entry.key);
      }
    }
    for (final key in entriesToRemove) {
      _entries.remove(key);
      changed = true;
    }

    final thumbPaths =
        _thumbs.values.map((e) => _normalize(e.path)).toSet();
    final thumbDirectory = Directory(_thumbDir!);
    await for (final entity in thumbDirectory.list()) {
      if (entity is! File) continue;
      if (!thumbPaths.contains(_normalize(entity.path))) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
    final thumbsToRemove = <String>[];
    for (final thumb in _thumbs.entries) {
      if (!await File(thumb.value.path).exists()) {
        thumbsToRemove.add(thumb.key);
      }
    }
    for (final key in thumbsToRemove) {
      _thumbs.remove(key);
      changed = true;
    }
    if (changed) {
      await _persistIndex();
      await _persistThumbIndex();
    }
  }

  String _normalize(String path) =>
      path.replaceAll('\\', '/').toLowerCase();

  String _fileHash(String cacheKey) => sha256.convert(utf8.encode(cacheKey)).toString();

  String mediaPathFor(String cacheKey) {
    return '$_mediaDir${Platform.pathSeparator}${_fileHash(cacheKey)}.bin';
  }

  String partPathFor(String cacheKey) => '${mediaPathFor(cacheKey)}.part';

  String thumbnailPathFor(String cacheKey) {
    return '$_thumbDir${Platform.pathSeparator}${_fileHash(cacheKey)}.img';
  }

  static String cacheKeyFor(String mediaId, int version, String quality) =>
      '$mediaId:v$version:$quality';

  Future<void> _persistIndex() async {
    if (_rootPath == null) return;
    final file = File('$_rootPath${Platform.pathSeparator}index.json');
    final payload = {
      'version': _indexVersion,
      'wifiPrefetchEnabled': _wifiPrefetchEnabled,
      'entries': {
        for (final entry in _entries.entries) entry.key: entry.value.toJson(),
      },
    };
    await _atomicWrite(file, utf8.encode(jsonEncode(payload)));
  }

  Future<void> _persistThumbIndex() async {
    if (_rootPath == null) return;
    final file = File('$_rootPath${Platform.pathSeparator}thumbnails.json');
    final payload = {
      'version': _indexVersion,
      'entries': {
        for (final entry in _thumbs.entries) entry.key: entry.value.toJson(),
      },
    };
    await _atomicWrite(file, utf8.encode(jsonEncode(payload)));
  }

  Future<void> _persistResumePositions() async {
    if (_rootPath == null) return;
    final file = File('$_rootPath${Platform.pathSeparator}resume.json');
    await _atomicWrite(file, utf8.encode(jsonEncode(_resumePositions)));
  }

  Future<void> _atomicWrite(File file, List<int> bytes) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    try {
      await temp.rename(file.path);
    } catch (_) {
      if (await file.exists()) await file.delete();
      await temp.rename(file.path);
    }
  }

  MediaCacheEntry? peek(String cacheKey) => _entries[cacheKey];

  MediaCacheEntry? entryForMedia(
    String mediaId,
    int version,
    String quality,
  ) =>
      _entries[cacheKeyFor(mediaId, version, quality)];

  Future<MediaCacheEntry?> getEntry(String cacheKey) async {
    await initialize();
    final entry = _entries[cacheKey];
    if (entry == null) return null;
    if (!await File(entry.path).exists()) {
      _entries.remove(cacheKey);
      await _persistIndex();
      return null;
    }
    final updated = entry.copyWith(lastAccessMs: _nowMs());
    _entries[cacheKey] = updated;
    await _persistIndex();
    return updated;
  }

  /// Retourne le fichier local uniquement s'il est complet et intègre.
  Future<File?> verifiedLocalFile(String cacheKey) async {
    await initialize();
    final entry = _entries[cacheKey];
    if (entry == null || !entry.complete) return null;
    final file = File(entry.path);
    if (!await file.exists()) {
      _entries.remove(cacheKey);
      await _persistIndex();
      return null;
    }
    final length = await file.length();
    if (entry.sizeBytes > 0 && length != entry.sizeBytes) {
      await removeEntry(cacheKey);
      return null;
    }
    if (entry.expectedSha256 != null && entry.expectedSha256!.isNotEmpty) {
      final digest = await _sha256OfFile(file);
      if (digest != entry.expectedSha256!.toLowerCase()) {
        await removeEntry(cacheKey);
        throw const MediaCacheException(
          'cache_integrity_error',
          'Le fichier en cache est corrompu et a été supprimé.',
        );
      }
    }
    final updated = entry.copyWith(lastAccessMs: _nowMs());
    _entries[cacheKey] = updated;
    await _persistIndex();
    return file;
  }

  Future<String> _sha256OfFile(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  Future<MediaCacheEntry> saveBytes({
    required String cacheKey,
    required String mediaId,
    required int version,
    String quality = '720p',
    required List<int> bytes,
    String? expectedSha256,
    MediaCacheMode mode = MediaCacheMode.fullOffline,
    bool pinned = false,
    String mimeType = 'video/mp4',
  }) async {
    return _guard(() async {
      await initialize();
      if (bytes.isEmpty) {
        throw const MediaCacheException('empty_file', 'Fichier vide.');
      }
      if (bytes.length > maxMediaBytes) {
        throw const MediaCacheException(
          'cache_entry_too_large',
          'Le média dépasse le budget du cache.',
        );
      }
      final digest = sha256.convert(bytes).toString();
      final expected = expectedSha256?.trim().toLowerCase();
      if (expected != null && expected.isNotEmpty && expected != digest) {
        throw const MediaCacheException(
          'cache_integrity_error',
          'Le SHA-256 du média ne correspond pas.',
        );
      }
      final finalPath = mediaPathFor(cacheKey);
      final temp = File('$finalPath.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      final finalFile = File(finalPath);
      if (await finalFile.exists()) await finalFile.delete();
      await temp.rename(finalFile.path);
      final now = _nowMs();
      final entry = MediaCacheEntry(
        cacheKey: cacheKey,
        mediaId: mediaId,
        version: version,
        quality: quality,
        mode: mode,
        path: finalPath,
        sizeBytes: bytes.length,
        downloadedBytes: bytes.length,
        expectedSha256: digest,
        complete: true,
        pinnedOffline: pinned,
        mimeType: mimeType,
        createdAtMs: _entries[cacheKey]?.createdAtMs ?? now,
        lastAccessMs: now,
      );
      _entries[cacheKey] = entry;
      await _persistIndex();
      await _enforceLimitsLocked(protectedKeys: {cacheKey});
      return _entries[cacheKey] ?? entry;
    });
  }

  Future<void> removeEntry(String cacheKey) async {
    final entry = _entries.remove(cacheKey);
    if (entry != null) {
      await _deleteFile(entry.path);
      await _deleteFile('${entry.path}.part');
    }
    await _deleteFile(partPathFor(cacheKey));
    await _persistIndex();
  }

  Future<void> _deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> setPinned(String cacheKey, bool pinned) async {
    return _guard(() async {
      await initialize();
      final entry = _entries[cacheKey];
      if (entry == null) return;
      _entries[cacheKey] = entry.copyWith(pinnedOffline: pinned);
      await _persistIndex();
    });
  }

  int _nowMs() => DateTime.now().millisecondsSinceEpoch;

  Future<int> enforceLimits({
    Set<String> protectedKeys = const {},
    bool force = false,
  }) {
    return _guard(
      () => _enforceLimitsLocked(
        protectedKeys: protectedKeys,
        force: force,
      ),
    );
  }

  Future<int> _enforceLimitsLocked({
    Set<String> protectedKeys = const {},
    bool force = false,
  }) async {
    var usage = _entries.values.fold<int>(
      0,
      (sum, e) => sum + (e.complete ? e.sizeBytes : e.downloadedBytes),
    );
    final cleanupThreshold = (maxMediaBytes * cleanupThresholdRatio).floor();
    if (!force && usage < cleanupThreshold) return 0;
    final target = (maxMediaBytes * evictionTargetRatio).floor();
    final candidates = _entries.values
        .where((e) =>
            !e.pinnedOffline && !protectedKeys.contains(e.cacheKey))
        .toList()
      ..sort((a, b) => a.lastAccessMs.compareTo(b.lastAccessMs));
    var evictedBytes = 0;
    for (final candidate in candidates) {
      if (usage <= target) break;
      final bytes =
          candidate.complete ? candidate.sizeBytes : candidate.downloadedBytes;
      _entries.remove(candidate.cacheKey);
      await _deleteFile(candidate.path);
      await _deleteFile('${candidate.path}.part');
      usage -= bytes;
      evictedBytes += bytes;
    }
    if (evictedBytes > 0) {
      await _persistIndex();
    }
    return evictedBytes;
  }

  /// Supprime les variantes d'anciennes versions non épinglées.
  Future<int> pruneOldVersions(
    Map<String, int> latestVersionByMediaId, {
    Set<String> protectedKeys = const {},
  }) async {
    return _guard(() async {
      await initialize();
      final removeKeys = <String>[];
      for (final entry in _entries.values) {
        final latest = latestVersionByMediaId[entry.mediaId];
        if (latest != null &&
            entry.version < latest &&
            !entry.pinnedOffline &&
            !protectedKeys.contains(entry.cacheKey)) {
          removeKeys.add(entry.cacheKey);
        }
      }
      for (final key in removeKeys) {
        await removeEntry(key);
      }
      return removeKeys.length;
    });
  }

  /// Nettoie les caches temporaires (streaming/partiels) sans toucher aux
  /// téléchargements hors ligne épinglés.
  Future<int> clearTemporary({Set<String> protectedKeys = const {}}) async {
    return _guard(() async {
      await initialize();
      final removeKeys = _entries.values
          .where((e) =>
              !e.pinnedOffline &&
              e.mode != MediaCacheMode.fullOffline &&
              !protectedKeys.contains(e.cacheKey))
          .map((e) => e.cacheKey)
          .toList();
      for (final key in removeKeys) {
        await removeEntry(key);
      }
      return removeKeys.length;
    });
  }

  Future<MediaCacheStats> stats() async {
    await initialize();
    final mediaBytes = _entries.values.fold<int>(
      0,
      (sum, e) => sum + (e.complete ? e.sizeBytes : e.downloadedBytes),
    );
    final thumbBytes =
        _thumbs.values.fold<int>(0, (sum, e) => sum + e.sizeBytes);
    return MediaCacheStats(
      mediaBytes: mediaBytes,
      mediaBudgetBytes: maxMediaBytes,
      thumbnailBytes: thumbBytes,
      thumbnailBudgetBytes: maxThumbnailBytes,
      entryCount: _entries.length,
      pinnedCount: _entries.values.where((e) => e.pinnedOffline).length,
      completeOfflineCount: _entries.values
          .where((e) => e.complete && e.mode == MediaCacheMode.fullOffline)
          .length,
    );
  }

  List<MediaCacheEntry> offlineEntries() => _entries.values
      .where((e) => e.complete && e.mode == MediaCacheMode.fullOffline)
      .toList()
    ..sort((a, b) => b.lastAccessMs.compareTo(a.lastAccessMs));

  // ── Resume positions ────────────────────────────────────────────────────

  int resumePositionMs(String mediaId) => _resumePositions[mediaId] ?? 0;

  void saveResumePosition(String mediaId, Duration position) {
    if (position > Duration.zero) {
      _resumePositions[mediaId] = position.inMilliseconds;
    } else {
      _resumePositions.remove(mediaId);
    }
    unawaited(_persistResumePositions());
  }

  Future<void> clearResumePosition(String mediaId) async {
    _resumePositions.remove(mediaId);
    await _persistResumePositions();
  }

  // ── Thumbnail cache ─────────────────────────────────────────────────────

  Future<File?> thumbnailFile(String cacheKey, {String? expectedSha256}) async {
    await initialize();
    final thumb = _thumbs[cacheKey];
    if (thumb == null) return null;
    final file = File(thumb.path);
    if (!await file.exists()) {
      _thumbs.remove(cacheKey);
      await _persistThumbIndex();
      return null;
    }
    if (expectedSha256 != null &&
        expectedSha256.isNotEmpty &&
        thumb.sha256 != null &&
        thumb.sha256!.toLowerCase() != expectedSha256.toLowerCase()) {
      _thumbs.remove(cacheKey);
      await _deleteFile(thumb.path);
      await _persistThumbIndex();
      return null;
    }
    thumb.lastAccessMs = _nowMs();
    await _persistThumbIndex();
    return file;
  }

  Future<File> saveThumbnailBytes({
    required String cacheKey,
    required List<int> bytes,
    String? expectedSha256,
  }) {
    return _guard(() async {
      await initialize();
      if (bytes.isEmpty) {
        throw const MediaCacheException('empty_file', 'Miniature vide.');
      }
      if (bytes.length > maxThumbnailBytes) {
        throw const MediaCacheException(
          'cache_entry_too_large',
          'La miniature dépasse le budget du cache.',
        );
      }
      final digest = sha256.convert(bytes).toString();
      final expected = expectedSha256?.trim().toLowerCase();
      if (expected != null && expected.isNotEmpty && expected != digest) {
        throw const MediaCacheException(
          'cache_integrity_error',
          'Le SHA-256 de la miniature ne correspond pas.',
        );
      }
      final path = thumbnailPathFor(cacheKey);
      final file = File(path);
      await file.writeAsBytes(bytes, flush: true);
      _thumbs[cacheKey] = _ThumbEntry(
        cacheKey: cacheKey,
        path: path,
        sizeBytes: bytes.length,
        sha256: digest,
        lastAccessMs: _nowMs(),
      );
      await _persistThumbIndex();
      await _enforceThumbnailLimitsLocked(protectedKeys: {cacheKey});
      return file;
    });
  }

  Future<int> _enforceThumbnailLimitsLocked({
    Set<String> protectedKeys = const {},
  }) async {
    var usage = _thumbs.values.fold<int>(0, (sum, e) => sum + e.sizeBytes);
    final threshold = (maxThumbnailBytes * cleanupThresholdRatio).floor();
    if (usage < threshold) return 0;
    final target = (maxThumbnailBytes * evictionTargetRatio).floor();
    final candidates = _thumbs.values
        .where((e) => !protectedKeys.contains(e.cacheKey))
        .toList()
      ..sort((a, b) => a.lastAccessMs.compareTo(b.lastAccessMs));
    var evicted = 0;
    for (final candidate in candidates) {
      if (usage <= target) break;
      _thumbs.remove(candidate.cacheKey);
      await _deleteFile(candidate.path);
      usage -= candidate.sizeBytes;
      evicted += candidate.sizeBytes;
    }
    await _persistThumbIndex();
    return evicted;
  }

  // ── Offline download with Range resume ──────────────────────────────────

  static bool prefetchAllowed({
    required bool userEnabled,
    required bool isUnmetered,
  }) =>
      userEnabled && isUnmetered;

  Future<void> setWifiPrefetchEnabled(bool enabled) async {
    await initialize();
    _wifiPrefetchEnabled = enabled;
    await _persistIndex();
  }

  Future<List<MediaCacheEntry>> prefetchOnWifi({
    required List<CloudMediaManifestEntry> items,
    required Future<CloudMediaPlayback> Function(CloudMediaManifestEntry entry)
        fetchPlayback,
    required ConnectivityStatus connectivity,
    void Function(int done, int total)? onProgress,
  }) async {
    if (!prefetchAllowed(
      userEnabled: _wifiPrefetchEnabled,
      isUnmetered: connectivity.isUnmetered,
    )) {
      return const [];
    }
    final results = <MediaCacheEntry>[];
    for (var i = 0; i < items.length; i++) {
      if (!connectivity.isUnmetered) break;
      final item = items[i];
      if (!item.offlineDownloadAllowed || item.variants.isEmpty) continue;
      final quality = item.variants.any((v) => v.quality == '480p')
          ? '480p'
          : item.variants.first.quality;
      final existing = entryForMedia(item.mediaId, item.version, quality);
      if (existing != null && existing.complete) {
        results.add(existing);
        continue;
      }
      try {
        final playback = await fetchPlayback(item);
        if (!playback.offlineDownloadAllowed) continue;
        final entry = await downloadOffline(
          playback,
          connectivity: connectivity,
          wifiOnly: true,
          pin: false,
        );
        results.add(entry);
      } catch (_) {
        // Best-effort: a prefetch failure never interrupts playback.
      }
      onProgress?.call(i + 1, items.length);
    }
    return results;
  }

  Future<MediaCacheEntry> downloadOffline(
    CloudMediaPlayback playback, {
    required ConnectivityStatus connectivity,
    bool wifiOnly = true,
    bool pin = true,
    String? expectedSha256,
    void Function(int received, int total)? onProgress,
    http.Client? client,
  }) async {
    await initialize();
    if (!playback.offlineDownloadAllowed) {
      throw const MediaCacheException(
        'offline_not_allowed',
        'Le téléchargement hors ligne n’est pas autorisé pour ce média.',
      );
    }
    if (connectivity.isMobile ||
        (wifiOnly && !connectivity.isUnmetered)) {
      throw const MediaCacheException(
        'wifi_required',
        'Téléchargement hors ligne disponible uniquement en Wi-Fi.',
      );
    }
    if (playback.playbackUrl.isEmpty) {
      throw const MediaCacheException(
        'invalid_playback',
        'URL de lecture cloud indisponible.',
      );
    }
    if (playback.expiresAt != null &&
        playback.expiresAt!.isBefore(DateTime.now().toUtc().subtract(
              const Duration(seconds: 5),
            ))) {
      throw const MediaCacheException(
        'playback_token_expired',
        'Jeton de lecture expiré, actualisez la lecture.',
      );
    }
    if (playback.sizeBytes > maxMediaBytes) {
      throw const MediaCacheException(
        'cache_entry_too_large',
        'Le média dépasse le budget du cache.',
      );
    }
    final cacheKey = cacheKeyFor(
      playback.mediaId,
      playback.version,
      playback.quality,
    );
    final sha = (expectedSha256 ?? playback.sha256)?.trim().toLowerCase();
    final partFile = File(partPathFor(cacheKey));
    final finalPath = mediaPathFor(cacheKey);
    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    var offset = 0;
    if (await partFile.exists()) {
      offset = await partFile.length();
    }
    await _recordPartial(
      cacheKey: cacheKey,
      playback: playback,
      finalPath: finalPath,
      downloadedBytes: offset,
      expectedSha256: sha,
    );
    if (playback.sizeBytes > 0 && offset >= playback.sizeBytes) {
      offset = 0;
      await partFile.writeAsBytes(const [], flush: true);
    }
    final headers = <String, String>{'Accept-Encoding': 'identity'};
    if (offset > 0) headers['Range'] = 'bytes=$offset-';
    http.StreamedResponse response;
    try {
      final request =
          http.Request('GET', Uri.parse(playback.playbackUrl))
            ..headers.addAll(headers);
      response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 404) {
        offset = 0;
        await partFile.writeAsBytes(const [], flush: true);
        final retryRequest =
            http.Request('GET', Uri.parse(playback.playbackUrl))
              ..headers.addAll({'Accept-Encoding': 'identity'});
        response = await httpClient
            .send(retryRequest)
            .timeout(const Duration(seconds: 30));
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const MediaCacheException(
          'playback_not_allowed',
          'Lecture non autorisée ou jeton expiré.',
        );
      }
      if (response.statusCode != 200 && response.statusCode != 206) {
        throw MediaCacheException(
          'download_failed',
          'Téléchargement impossible (${response.statusCode}).',
        );
      }
      final append = response.statusCode == 206 && offset > 0;
      final sink = append
          ? await partFile.open(mode: FileMode.append)
          : await partFile.open(mode: FileMode.write);
      var received = append ? offset : 0;
      try {
        await for (final chunk in response.stream) {
          if (!connectivity.isOnline ||
              (wifiOnly && !connectivity.isUnmetered)) {
            throw const MediaCacheException(
              'network_switched',
              'Téléchargement interrompu : réseau modifié.',
            );
          }
          await sink.writeFrom(chunk);
          received += chunk.length;
          if (connectivity.isOnline) {
            onProgress?.call(received, playback.sizeBytes);
          }
        }
      } finally {
        await sink.close();
      }
      final length = await partFile.length();
      if (playback.sizeBytes > 0 && length != playback.sizeBytes) {
        throw const MediaCacheException(
          'download_incomplete',
          'Téléchargement incomplet, reprise possible ultérieurement.',
        );
      }
      if (sha != null && sha.isNotEmpty) {
        final digest = await _sha256OfFile(partFile);
        if (digest != sha) {
          await partFile.delete();
          throw const MediaCacheException(
            'cache_integrity_error',
            'Le SHA-256 du média téléchargé est invalide.',
          );
        }
      }
      final finalFile = File(finalPath);
      if (await finalFile.exists()) await finalFile.delete();
      await partFile.rename(finalPath);
      return await _guard(() async {
        final now = _nowMs();
        final entry = MediaCacheEntry(
          cacheKey: cacheKey,
          mediaId: playback.mediaId,
          version: playback.version,
          quality: playback.quality,
          mode: MediaCacheMode.fullOffline,
          path: finalPath,
          sizeBytes: length,
          downloadedBytes: length,
          expectedSha256: sha ?? await _sha256OfFile(finalFile),
          complete: true,
          pinnedOffline: pin,
          mimeType: playback.mimeType,
          createdAtMs: _entries[cacheKey]?.createdAtMs ?? now,
          lastAccessMs: now,
        );
        _entries[cacheKey] = entry;
        await _persistIndex();
        await _enforceLimitsLocked(protectedKeys: {cacheKey});
        return _entries[cacheKey] ?? entry;
      });
    } on MediaCacheException {
      await _updatePartialBytes(cacheKey);
      rethrow;
    } on TimeoutException {
      await _updatePartialBytes(cacheKey);
      throw const MediaCacheException(
        'download_timeout',
        'Le téléchargement a expiré, reprise possible.',
      );
    } catch (error) {
      await _updatePartialBytes(cacheKey);
      throw MediaCacheException(
        'download_failed',
        'Téléchargement interrompu : ${error.runtimeType}.',
      );
    } finally {
      if (ownsClient) httpClient.close();
    }
  }

  Future<void> _recordPartial({
    required String cacheKey,
    required CloudMediaPlayback playback,
    required String finalPath,
    required int downloadedBytes,
    String? expectedSha256,
  }) async {
    await _guard(() async {
      final existing = _entries[cacheKey];
      if (existing != null && existing.complete) return;
      final now = _nowMs();
      _entries[cacheKey] = MediaCacheEntry(
        cacheKey: cacheKey,
        mediaId: playback.mediaId,
        version: playback.version,
        quality: playback.quality,
        mode: MediaCacheMode.partial,
        path: finalPath,
        sizeBytes: playback.sizeBytes,
        downloadedBytes: downloadedBytes,
        expectedSha256: expectedSha256,
        complete: false,
        pinnedOffline: false,
        mimeType: playback.mimeType,
        createdAtMs: existing?.createdAtMs ?? now,
        lastAccessMs: now,
      );
      await _persistIndex();
    });
  }

  Future<void> _updatePartialBytes(String cacheKey) async {
    await _guard(() async {
      final existing = _entries[cacheKey];
      if (existing == null || existing.complete) return;
      try {
        final part = File(partPathFor(cacheKey));
        final length = await part.exists() ? await part.length() : 0;
        _entries[cacheKey] = existing.copyWith(
          downloadedBytes: length,
          lastAccessMs: _nowMs(),
        );
        await _persistIndex();
      } catch (_) {}
    });
  }
}

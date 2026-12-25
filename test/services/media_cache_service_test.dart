import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:projetmobile/models/media_models.dart';
import 'package:projetmobile/services/connectivity_service.dart';
import 'package:projetmobile/services/media_cache_service.dart';

class _FakeConnectivity implements ConnectivityStatus {
  @override
  bool isOnline = true;
  @override
  bool isMobile;
  @override
  bool isUnmetered;

  _FakeConnectivity({
    this.isMobile = false,
    this.isUnmetered = true,
  });
}

Future<MediaCacheService> _newCache(
  Directory root, {
  int maxMediaBytes = 1000,
  int maxThumbnailBytes = 300,
}) async {
  final cache = MediaCacheService(
    rootDirectory: root,
    maxMediaBytes: maxMediaBytes,
    maxThumbnailBytes: maxThumbnailBytes,
  );
  await cache.initialize();
  return cache;
}

List<int> _bytes(int length, [int seed = 1]) =>
    List<int>.generate(length, (i) => (i + seed) % 251);

CloudMediaPlayback _playback({
  required String mediaId,
  required int version,
  required String quality,
  required int sizeBytes,
  String? sha256,
  bool offlineAllowed = true,
  DateTime? expiresAt,
}) {
  return CloudMediaPlayback(
    playbackUrl: 'https://api.example.test/api/media/stream/test-token',
    mediaId: mediaId,
    exerciseId: 'ex-1',
    version: version,
    quality: quality,
    mimeType: 'video/mp4',
    sizeBytes: sizeBytes,
    sha256: sha256,
    expiresAt: expiresAt ?? DateTime.now().toUtc().add(const Duration(minutes: 5)),
    expiresInSeconds: 300,
    supportsRange: true,
    offlineDownloadAllowed: offlineAllowed,
    cacheKey: '$mediaId:v$version',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('sport_energy_cache_test_');
  });

  tearDown(() async {
    try {
      if (await root.exists()) await root.delete(recursive: true);
    } catch (_) {}
  });

  group('MediaCacheService defaults', () {
    test('respecte les budgets 500 Mo et seuils 80/70 %', () {
      final cache = MediaCacheService();
      expect(cache.maxMediaBytes, 500 * 1024 * 1024);
      expect(cache.maxThumbnailBytes, 50 * 1024 * 1024);
      expect(MediaCacheService.cleanupThresholdRatio, 0.80);
      expect(MediaCacheService.evictionTargetRatio, 0.70);
    });

    test('clé de cache versionnée inclut qualité', () {
      expect(
        MediaCacheService.cacheKeyFor('media-1', 3, '720p'),
        'media-1:v3:720p',
      );
    });
  });

  group('MediaCacheService storage & integrity', () {
    test('enregistre un fichier vérifié SHA-256 et le relit', () async {
      final cache = await _newCache(root);
      final data = _bytes(120);
      final digest = sha256.convert(data).toString();
      final key = MediaCacheService.cacheKeyFor('m1', 1, '720p');
      final entry = await cache.saveBytes(
        cacheKey: key,
        mediaId: 'm1',
        version: 1,
        quality: '720p',
        bytes: data,
        expectedSha256: digest,
        pinned: true,
      );
      expect(entry.complete, isTrue);
      expect(entry.sizeBytes, 120);
      expect(entry.expectedSha256, digest);
      final file = await cache.verifiedLocalFile(key);
      expect(file, isNotNull);
      expect(await file!.readAsBytes(), data);
    });

    test('refuse un SHA-256 incorrect sans écrire le fichier', () async {
      final cache = await _newCache(root);
      final key = MediaCacheService.cacheKeyFor('m1', 1, '720p');
      await expectLater(
        cache.saveBytes(
          cacheKey: key,
          mediaId: 'm1',
          version: 1,
          bytes: _bytes(50),
          expectedSha256: List.filled(64, '0').join(),
        ),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'cache_integrity_error',
          ),
        ),
      );
      expect(cache.peek(key), isNull);
    });

    test('détecte une corruption locale et supprime l’entrée', () async {
      final cache = await _newCache(root);
      final data = _bytes(80);
      final digest = sha256.convert(data).toString();
      final key = MediaCacheService.cacheKeyFor('m1', 1, '720p');
      final entry = await cache.saveBytes(
        cacheKey: key,
        mediaId: 'm1',
        version: 1,
        bytes: data,
        expectedSha256: digest,
      );
      final corrupted = _bytes(80, 7);
      await File(entry.path).writeAsBytes(corrupted, flush: true);
      await expectLater(
        cache.verifiedLocalFile(key),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'cache_integrity_error',
          ),
        ),
      );
      expect(cache.peek(key), isNull);
    });

    test('nettoie les fichiers orphelins au démarrage', () async {
      final mediaDir = Directory('${root.path}${Platform.pathSeparator}media');
      await mediaDir.create(recursive: true);
      final stray = File('${mediaDir.path}${Platform.pathSeparator}stray.bin');
      await stray.writeAsBytes([1, 2, 3]);
      final cache = await _newCache(root);
      expect(cache.isInitialized, isTrue);
      expect(await stray.exists(), isFalse);
    });
  });

  group('MediaCacheService LRU & budgets', () {
    test('déclenche le nettoyage à 80 % et évince LRU jusqu’à 70 %', () async {
      final cache = await _newCache(root);
      Future<MediaCacheEntry> put(String id, {bool pinned = false}) async {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        return cache.saveBytes(
          cacheKey: MediaCacheService.cacheKeyFor(id, 1, '720p'),
          mediaId: id,
          version: 1,
          bytes: _bytes(300, id.hashCode),
          pinned: pinned,
        );
      }

      await put('A');
      await put('B');
      await put('C');
      // 900 > 800 octets : A (LRU) est évincé pour revenir sous 700.
      expect(cache.peek(MediaCacheService.cacheKeyFor('A', 1, '720p')), isNull);
      expect(cache.peek(MediaCacheService.cacheKeyFor('B', 1, '720p')), isNotNull);
      expect(cache.peek(MediaCacheService.cacheKeyFor('C', 1, '720p')), isNotNull);

      await cache.getEntry(MediaCacheService.cacheKeyFor('B', 1, '720p'));
      await put('D');
      // B vient d'être relu : C devient le plus ancien et est évincé.
      expect(cache.peek(MediaCacheService.cacheKeyFor('C', 1, '720p')), isNull);
      expect(cache.peek(MediaCacheService.cacheKeyFor('B', 1, '720p')), isNotNull);
      expect(cache.peek(MediaCacheService.cacheKeyFor('D', 1, '720p')), isNotNull);
    });

    test('les téléchargements épinglés ne sont jamais évincés', () async {
      final cache = await _newCache(root);
      await cache.saveBytes(
        cacheKey: MediaCacheService.cacheKeyFor('pinned', 1, '720p'),
        mediaId: 'pinned',
        version: 1,
        bytes: _bytes(300, 1),
        pinned: true,
      );
      for (final id in ['B', 'C', 'D']) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        await cache.saveBytes(
          cacheKey: MediaCacheService.cacheKeyFor(id, 1, '720p'),
          mediaId: id,
          version: 1,
          bytes: _bytes(300, id.hashCode),
        );
      }
      expect(
        cache.peek(MediaCacheService.cacheKeyFor('pinned', 1, '720p')),
        isNotNull,
      );
      await cache.enforceLimits(force: true);
      expect(
        cache.peek(MediaCacheService.cacheKeyFor('pinned', 1, '720p')),
        isNotNull,
      );
    });

    test('respecte les clés protégées lors du nettoyage forcé', () async {
      final cache = await _newCache(root);
      for (final id in ['A', 'B', 'C']) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        await cache.saveBytes(
          cacheKey: MediaCacheService.cacheKeyFor(id, 1, '720p'),
          mediaId: id,
          version: 1,
          bytes: _bytes(300, id.hashCode),
        );
      }
      final keyA = MediaCacheService.cacheKeyFor('A', 1, '720p');
      final keyB = MediaCacheService.cacheKeyFor('B', 1, '720p');
      await cache.enforceLimits(force: true, protectedKeys: {keyB});
      expect(cache.peek(keyB), isNotNull);
      expect(cache.peek(keyA), isNull);
    });

    test('purge les anciennes versions non épinglées', () async {
      final cache = await _newCache(root, maxMediaBytes: 10000);
      final keyV1 = MediaCacheService.cacheKeyFor('m1', 1, '720p');
      final keyV2 = MediaCacheService.cacheKeyFor('m1', 2, '720p');
      await cache.saveBytes(
        cacheKey: keyV1,
        mediaId: 'm1',
        version: 1,
        bytes: _bytes(100),
      );
      await cache.saveBytes(
        cacheKey: keyV2,
        mediaId: 'm1',
        version: 2,
        bytes: _bytes(100, 2),
      );
      final removed = await cache.pruneOldVersions({'m1': 2});
      expect(removed, 1);
      expect(cache.peek(keyV1), isNull);
      expect(cache.peek(keyV2), isNotNull);
    });

    test('sépare le budget miniatures et applique LRU', () async {
      final cache = await _newCache(root, maxThumbnailBytes: 300);
      for (final id in ['t1', 't2', 't3']) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
        await cache.saveThumbnailBytes(cacheKey: id, bytes: _bytes(100));
      }
      expect(await cache.thumbnailFile('t1'), isNull);
      expect(await cache.thumbnailFile('t2'), isNotNull);
      expect(await cache.thumbnailFile('t3'), isNotNull);
      final stats = await cache.stats();
      expect(stats.thumbnailBytes, lessThanOrEqualTo(300));
      expect(stats.mediaBytes, 0);
    });

    test('clearTemporary conserve les téléchargements hors ligne épinglés',
        () async {
      final cache = await _newCache(root, maxMediaBytes: 10000);
      final pinnedKey = MediaCacheService.cacheKeyFor('p', 1, '720p');
      final tempKey = MediaCacheService.cacheKeyFor('t', 1, '720p');
      await cache.saveBytes(
        cacheKey: pinnedKey,
        mediaId: 'p',
        version: 1,
        bytes: _bytes(50),
        pinned: true,
      );
      await cache.saveBytes(
        cacheKey: tempKey,
        mediaId: 't',
        version: 1,
        bytes: _bytes(50, 2),
        mode: MediaCacheMode.streaming,
      );
      final removed = await cache.clearTemporary();
      expect(removed, 1);
      expect(cache.peek(pinnedKey), isNotNull);
      expect(cache.peek(tempKey), isNull);
    });
  });

  group('MediaCacheService resume positions', () {
    test('persiste et recharge la position de reprise', () async {
      final cache = await _newCache(root);
      cache.saveResumePosition('media-1', const Duration(seconds: 12));
      expect(cache.resumePositionMs('media-1'), 12000);

      // La persistance est « fire-and-forget » : on attend que resume.json soit
      // réellement écrit plutôt qu'un délai fixe (source de flakiness en charge).
      final resumeFile =
          File('${root.path}${Platform.pathSeparator}resume.json');
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      var persisted = false;
      while (DateTime.now().isBefore(deadline)) {
        if (await resumeFile.exists() &&
            (await resumeFile.readAsString()).contains('12000')) {
          persisted = true;
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(persisted, isTrue,
          reason: 'resume.json doit contenir la position persistée');

      final reloaded = await _newCache(root);
      expect(reloaded.resumePositionMs('media-1'), 12000);
      await reloaded.clearResumePosition('media-1');
      expect(reloaded.resumePositionMs('media-1'), 0);
    });
  });

  group('MediaCacheService offline downloads', () {
    test('refuse hors ligne si la licence ne le permet pas', () async {
      final cache = await _newCache(root);
      final playback = _playback(
        mediaId: 'm1',
        version: 1,
        quality: '720p',
        sizeBytes: 10,
        offlineAllowed: false,
      );
      await expectLater(
        cache.downloadOffline(playback, connectivity: _FakeConnectivity()),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'offline_not_allowed',
          ),
        ),
      );
    });

    test('refuse les données mobiles pour le téléchargement hors ligne',
        () async {
      final cache = await _newCache(root);
      final playback = _playback(
        mediaId: 'm1',
        version: 1,
        quality: '720p',
        sizeBytes: 10,
      );
      await expectLater(
        cache.downloadOffline(
          playback,
          connectivity: _FakeConnectivity(
            isMobile: true,
            isUnmetered: false,
          ),
        ),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'wifi_required',
          ),
        ),
      );
    });

    test('reprend un téléchargement partiel avec Range et vérifie SHA-256',
        () async {
      final cache = await _newCache(root, maxMediaBytes: 10000);
      final full = _bytes(240, 3);
      final digest = sha256.convert(full).toString();
      final key = MediaCacheService.cacheKeyFor('m-resume', 1, '720p');
      final part = File(cache.partPathFor(key));
      await part.parent.create(recursive: true);
      await part.writeAsBytes(full.sublist(0, 90), flush: true);
      var sawRange = false;
      final client = MockClient((request) async {
        sawRange = request.headers['Range'] == 'bytes=90-';
        return http.Response.bytes(
          full.sublist(90),
          206,
          headers: {
            'content-type': 'video/mp4',
            'content-range': 'bytes 90-239/240',
          },
        );
      });
      final playback = _playback(
        mediaId: 'm-resume',
        version: 1,
        quality: '720p',
        sizeBytes: full.length,
        sha256: digest,
      );
      final entry = await cache.downloadOffline(
        playback,
        connectivity: _FakeConnectivity(),
        client: client,
      );
      expect(sawRange, isTrue);
      expect(entry.complete, isTrue);
      expect(entry.mode, MediaCacheMode.fullOffline);
      expect(entry.pinnedOffline, isTrue);
      expect(entry.sizeBytes, full.length);
      final file = await cache.verifiedLocalFile(key);
      expect(file, isNotNull);
      expect(await file!.readAsBytes(), full);
      expect(await part.exists(), isFalse);
    });

    test('un échec réseau conserve une entrée partielle reprenable', () async {
      final cache = await _newCache(root, maxMediaBytes: 10000);
      final full = _bytes(100, 5);
      final key = MediaCacheService.cacheKeyFor('m-fail', 1, '720p');
      final client = MockClient((request) async {
        return http.Response('forbidden', 403);
      });
      final playback = _playback(
        mediaId: 'm-fail',
        version: 1,
        quality: '720p',
        sizeBytes: full.length,
      );
      await expectLater(
        cache.downloadOffline(
          playback,
          connectivity: _FakeConnectivity(),
          client: client,
        ),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'playback_not_allowed',
          ),
        ),
      );
      final partial = cache.peek(key);
      expect(partial, isNotNull);
      expect(partial!.complete, isFalse);
      expect(partial.mode, MediaCacheMode.partial);
    });

    test('refuse un jeton de lecture expiré', () async {
      final cache = await _newCache(root);
      final playback = _playback(
        mediaId: 'm-exp',
        version: 1,
        quality: '720p',
        sizeBytes: 10,
        expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
      await expectLater(
        cache.downloadOffline(playback, connectivity: _FakeConnectivity()),
        throwsA(
          isA<MediaCacheException>().having(
            (e) => e.code,
            'code',
            'playback_token_expired',
          ),
        ),
      );
    });

    test('le préchargement Wi-Fi est opt-in et jamais mobile', () async {
      expect(
        MediaCacheService.prefetchAllowed(userEnabled: false, isUnmetered: true),
        isFalse,
      );
      expect(
        MediaCacheService.prefetchAllowed(userEnabled: true, isUnmetered: false),
        isFalse,
      );
      expect(
        MediaCacheService.prefetchAllowed(userEnabled: true, isUnmetered: true),
        isTrue,
      );
      final cache = await _newCache(root);
      expect(cache.wifiPrefetchEnabled, isFalse);
      await cache.setWifiPrefetchEnabled(true);
      expect(cache.wifiPrefetchEnabled, isTrue);
    });
  });

  group('Connectivity classification', () {
    test('classe correctement wifi, mobile, ethernet et hors ligne', () {
      expect(connectionKindFromResults([]), ConnectionKind.offline);
      expect(
        connectionKindFromResults([ConnectivityResult.mobile]),
        ConnectionKind.mobile,
      );
      expect(
        connectionKindFromResults([ConnectivityResult.wifi]),
        ConnectionKind.wifi,
      );
      expect(
        connectionKindFromResults([
          ConnectivityResult.wifi,
          ConnectivityResult.mobile,
        ]),
        ConnectionKind.wifi,
      );
      expect(
        connectionKindFromResults([ConnectivityResult.ethernet]),
        ConnectionKind.ethernet,
      );
    });
  });

  group('Cloud media models', () {
    test('parse les réponses publiques, manifest et dashboard', () {
      final item = CloudMediaCatalogItem.fromJson(
        jsonDecode(
          jsonEncode({
            'mediaId': 'm1',
            'exerciseId': 'ex1',
            'title': 'Squat',
            'description': 'Desc',
            'category': 'Jambes',
            'difficulty': 'Débutant',
            'targetMuscles': ['Quadriceps'],
            'equipment': ['Poids du corps'],
            'availableQualities': ['480p', '720p'],
            'thumbnailAvailable': true,
            'version': 2,
            'offlineDownloadAllowed': true,
          }),
        ) as Map<String, dynamic>,
      );
      expect(item.mediaId, 'm1');
      expect(item.availableQualities, ['480p', '720p']);
      expect(item.offlineDownloadAllowed, isTrue);

      final manifest = CloudMediaManifest.fromJson({
        'version': 1,
        'generatedAt': '2026-12-25T10:00:00Z',
        'total': 1,
        'items': [
          {
            'mediaId': 'm1',
            'exerciseId': 'ex1',
            'version': 2,
            'cacheKey': 'm1:v2',
            'offlineDownloadAllowed': true,
            'variants': [
              {
                'quality': '720p',
                'sizeBytes': 1234,
                'sha256': 'abc',
                'mimeType': 'video/mp4',
              },
            ],
            'thumbnail': {
              'cacheKey': 'm1:v2:thumb',
              'sizeBytes': 100,
              'sha256': 'def',
              'mimeType': 'image/webp',
            },
          },
        ],
      });
      expect(manifest.items.single.cacheKey, 'm1:v2');
      expect(manifest.items.single.variants.single.sizeBytes, 1234);
      expect(manifest.items.single.thumbnailCacheKey, 'm1:v2:thumb');

      final stats = CloudMediaDashboardStats.fromJson({
        'totalRecords': 406,
        'permissionRequired': 279,
        'pendingVerification': 127,
        'storageUsedBytes': 1000,
        'storageBudgetBytes': 10000,
        'byCategory': [
          {'category': 'Cardio', 'count': 5},
        ],
      });
      expect(stats.totalRecords, 406);
      expect(stats.storageUsageRatio, closeTo(0.1, 0.0001));
      expect(stats.byCategory.single.key, 'Cardio');

      final record = CloudMediaAdminRecord.fromJson({
        'mediaId': 'p1',
        'exerciseId': 'ex1',
        'title': 'T',
        'rights': {
          'rightsStatus': 'authorized_for_reuse',
          'authorizedUses': ['download', 'hosting', 'streaming', 'reuse'],
          'evidenceReference': 'contract-1',
          'verifiedAt': '2026-12-01T00:00:00Z',
          'contactAttempts': [
            {'channel': 'email', 'summary': 'Sent'},
          ],
        },
        'media': {'fileSize': 100, 'storageKey': 'media/exercises/x/v1/video-720p.mp4'},
        'productionApproved': true,
        'canPlay': true,
      });
      expect(record.rightsStatus, 'authorized_for_reuse');
      expect(record.hasStorage, isTrue);
      expect(record.canPlay, isTrue);
    });
  });
}

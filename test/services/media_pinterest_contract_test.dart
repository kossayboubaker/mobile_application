import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/media_playback_service.dart';
import 'package:projetmobile/services/mongo_api_service.dart';

/// Vérifie que l'intégration Pinterest (métadonnées seules) respecte le
/// contrat réel de FastAPI `POST /api/admin/media/import/pinterest`.
void main() {
  group('Import Pinterest — contrat du rapport', () {
    test('les compteurs utilisent les clés réelles renvoyées par FastAPI', () {
      final keys = MediaPlaybackService.pinterestImportMetrics
          .map((pair) => pair.first)
          .toList();
      expect(keys, const [
        'totalCandidates',
        'pendingVerification',
        'pendingPermissions',
        'authorizedCandidates',
        'createdRecords',
        'mediaDownloaded',
        'mediaUploaded',
      ]);
    });

    test('le rapport n\'expose jamais les clés du tableau de bord', () {
      final keys = MediaPlaybackService.pinterestImportMetrics
          .map((pair) => pair.first)
          .toSet();
      // `permissionRequired`/`totalRecords` appartiennent au dashboard média,
      // pas au rapport d'import : ne jamais les confondre.
      expect(keys.contains('permissionRequired'), isFalse);
      expect(keys.contains('authorized'), isFalse);
      expect(keys.contains('pendingPermissions'), isTrue);
      expect(keys.contains('authorizedCandidates'), isTrue);
    });

    test('chaque compteur possède un libellé lisible', () {
      for (final pair in MediaPlaybackService.pinterestImportMetrics) {
        expect(pair.length, 2);
        expect(pair[0].isNotEmpty, isTrue);
        expect(pair[1].isNotEmpty, isTrue);
      }
    });
  });

  group('Import Pinterest — mode d\'intégration', () {
    test('l\'endpoint encode dry_run en paramètre de requête', () {
      final uri = MongoApiService.uri(
        '/admin/media/import/pinterest',
        const {'dry_run': 'false'},
      );
      expect(uri.path, '/api/admin/media/import/pinterest');
      expect(uri.queryParameters['dry_run'], 'false');
    });

    test('sans query, l\'URL reste propre (défaut serveur = dry-run)', () {
      final uri = MongoApiService.uri('/admin/media/import/pinterest');
      expect(uri.query, isEmpty);
    });
  });
}

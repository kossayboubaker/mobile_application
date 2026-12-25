import '../models/athlete_program.dart';
import 'mongo_api_service.dart';

/// Client des endpoints du moteur de programme adaptatif (Phase 3, §2).
///
/// Aucune logique métier n'est dupliquée côté Flutter : la génération, la
/// version et l'adaptation proviennent exclusivement de FastAPI. L'aperçu ne
/// persiste rien ; l'activation crée une version (validation humaine).
class AthleteProgramService {
  const AthleteProgramService();

  static bool get isAvailable => MongoApiService.hasSession;

  /// Génère un aperçu déterministe (aucune écriture en base).
  Future<AthleteProgram> generatePreview() async {
    final data = await MongoApiService.postJson(
      '/athlete/program/generate',
      const {},
      auth: true,
    );
    return AthleteProgram.fromJson(
      Map<String, dynamic>.from(data['program'] as Map? ?? const {}),
    );
  }

  /// Active et versionne un programme (régénéré côté serveur).
  Future<AthleteProgram> activate({String? label, String? note}) async {
    final data = await MongoApiService.postJson(
      '/athlete/program/activate',
      {
        if (label != null && label.trim().isNotEmpty) 'label': label.trim(),
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      auth: true,
    );
    return AthleteProgram.fromJson(
      Map<String, dynamic>.from(data['program'] as Map? ?? const {}),
    );
  }

  /// Programme actif courant, ou `null` si aucun programme n'est activé.
  Future<AthleteProgram?> getCurrent() async {
    final data = await MongoApiService.getJson(
      '/athlete/program/current',
      auth: true,
    );
    final program = data['program'];
    if (program is! Map) return null;
    return AthleteProgram.fromJson(Map<String, dynamic>.from(program));
  }

  Future<ProgramHistory> history({int limit = 20, int offset = 0}) async {
    final data = await MongoApiService.getJson(
      '/athlete/program/history',
      query: {'limit': '$limit', 'offset': '$offset'},
      auth: true,
    );
    return ProgramHistory.fromJson(data);
  }

  Future<AthleteProgram> getVersion(String id) async {
    final data = await MongoApiService.getJson(
      '/athlete/program/$id',
      auth: true,
    );
    return AthleteProgram.fromJson(
      Map<String, dynamic>.from(data['program'] as Map? ?? const {}),
    );
  }

  Future<ProgramAdaptation> getAdaptation({int weeks = 4}) async {
    final data = await MongoApiService.getJson(
      '/athlete/program/adaptation',
      query: {'weeks': '$weeks'},
      auth: true,
    );
    return ProgramAdaptation.fromJson(
      Map<String, dynamic>.from(data['adaptation'] as Map? ?? const {}),
    );
  }
}

/// Libellés lisibles partagés (matériel, difficulté) — présentation uniquement.
abstract final class ProgramLabels {
  static const Map<String, String> equipment = {
    'bodyweight': 'Poids du corps',
    'dumbbell': 'Haltères',
    'barbell': 'Barre',
    'kettlebell': 'Kettlebell',
    'bands': 'Élastiques',
    'machine': 'Machines',
    'cable': 'Poulies',
    'medicine_ball': 'Ballon medicine',
    'stability_ball': 'Ballon de gym',
    'foam_roller': 'Rouleau de mousse',
    'other': 'Autre',
  };

  static const Map<String, String> difficulty = {
    'debutant': 'Débutant',
    'intermediaire': 'Intermédiaire',
    'avance': 'Avancé',
  };

  static String equipmentLabel(String token) =>
      equipment[token] ?? token;

  static String difficultyLabel(String? token) =>
      difficulty[token ?? ''] ?? (token ?? '—');
}

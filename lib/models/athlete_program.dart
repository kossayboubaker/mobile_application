/// Modèles du moteur de programme adaptatif par règles (Phase 3, §2).
///
/// Reflètent exactement les réponses de FastAPI : `POST /api/athlete/program/generate`,
/// `POST /api/athlete/program/activate`, `GET /api/athlete/program/current`,
/// `GET /api/athlete/program/history`, `GET /api/athlete/program/{id}` et
/// `GET /api/athlete/program/adaptation`. Aucune donnée n'est inventée : les
/// champs absents restent `null` ou vides.
library;

/// Une entrée d'exercice (échauffement, exercice principal ou retour au calme).
class ProgramExerciseEntry {
  final String? exerciseId;
  final String name;
  final String nameFr;
  final String? category;
  final String? difficulty;
  final String? equipment;
  final bool isCompound;
  final List<String> targetMuscles;
  final List<String> secondaryMuscles;
  final int sets;
  final String? reps;
  final int? restSeconds;
  final String? tempo;
  final int? holdSeconds;
  final String guide;

  const ProgramExerciseEntry({
    this.exerciseId,
    required this.name,
    required this.nameFr,
    this.category,
    this.difficulty,
    this.equipment,
    this.isCompound = false,
    this.targetMuscles = const [],
    this.secondaryMuscles = const [],
    this.sets = 1,
    this.reps,
    this.restSeconds,
    this.tempo,
    this.holdSeconds,
    this.guide = '',
  });

  factory ProgramExerciseEntry.fromJson(Map<String, dynamic> json) {
    return ProgramExerciseEntry(
      exerciseId: json['exerciseId']?.toString(),
      name: (json['name'] ?? '').toString(),
      nameFr: (json['nameFr'] ?? json['name'] ?? '').toString(),
      category: json['category']?.toString(),
      difficulty: json['difficulty']?.toString(),
      equipment: json['equipment']?.toString(),
      isCompound: json['isCompound'] == true,
      targetMuscles: _stringList(json['targetMuscles']),
      secondaryMuscles: _stringList(json['secondaryMuscles']),
      sets: _asInt(json['sets']) ?? 1,
      reps: json['reps']?.toString(),
      restSeconds: _asInt(json['restSeconds']),
      tempo: json['tempo']?.toString(),
      holdSeconds: _asInt(json['holdSeconds']),
      guide: (json['guide'] ?? '').toString(),
    );
  }

  String get displayName => nameFr.isNotEmpty ? nameFr : name;

  /// Entrée de mobilité (échauffement / retour au calme) plutôt qu'un exercice.
  bool get isMobility => holdSeconds != null && holdSeconds! > 0;

  /// Prescription lisible : « 4 × 8-12 · repos 90 s » ou « maintien 30 s ».
  String get prescriptionLabel {
    if (isMobility) return 'Maintien ${holdSeconds}s × $sets';
    final repsLabel = reps ?? '';
    final rest = restSeconds != null ? ' · repos ${restSeconds}s' : '';
    final tempoLabel =
        (tempo != null && tempo!.isNotEmpty) ? ' · tempo $tempo' : '';
    return '$sets × $repsLabel$rest$tempoLabel';
  }
}

/// Une séance d'une journée du programme.
class ProgramDay {
  final String day;
  final String dayLabel;
  final String focus;
  final String focusLabel;
  final String title;
  final List<ProgramExerciseEntry> warmup;
  final List<ProgramExerciseEntry> exercises;
  final List<ProgramExerciseEntry> cooldown;
  final int estimatedMinutes;
  final List<String> targetMuscles;

  const ProgramDay({
    required this.day,
    required this.dayLabel,
    required this.focus,
    required this.focusLabel,
    required this.title,
    this.warmup = const [],
    this.exercises = const [],
    this.cooldown = const [],
    this.estimatedMinutes = 0,
    this.targetMuscles = const [],
  });

  factory ProgramDay.fromJson(Map<String, dynamic> json) {
    List<ProgramExerciseEntry> entries(dynamic raw) => _asList(raw)
        .whereType<Map>()
        .map((e) => ProgramExerciseEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return ProgramDay(
      day: (json['day'] ?? '').toString(),
      dayLabel: (json['dayLabel'] ?? '').toString(),
      focus: (json['focus'] ?? '').toString(),
      focusLabel: (json['focusLabel'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      warmup: entries(json['warmup']),
      exercises: entries(json['exercises']),
      cooldown: entries(json['cooldown']),
      estimatedMinutes: _asInt(json['estimatedMinutes']) ?? 0,
      targetMuscles: _stringList(json['targetMuscles']),
    );
  }

  int get exerciseCount => exercises.length;
}

/// Contexte utilisé pour générer le programme (transparence des données réelles).
class ProgramBasedOn {
  final num profileCompleteness;
  final int activeGoalsCount;
  final num? assessmentScore;
  final String? assessmentLevel;

  const ProgramBasedOn({
    this.profileCompleteness = 0,
    this.activeGoalsCount = 0,
    this.assessmentScore,
    this.assessmentLevel,
  });

  factory ProgramBasedOn.fromJson(Map<String, dynamic> json) {
    return ProgramBasedOn(
      profileCompleteness: _asNum(json['profileCompleteness']) ?? 0,
      activeGoalsCount: _asInt(json['activeGoalsCount']) ?? 0,
      assessmentScore: _asNum(json['assessmentScore']),
      assessmentLevel: json['assessmentLevel']?.toString(),
    );
  }
}

/// Un programme hebdomadaire (aperçu `preview` ou version `active`/`superseded`).
class AthleteProgram {
  final String? id;
  final int? version;
  final String status;
  final String? label;
  final String? note;
  final String? activatedAt;
  final String? generatedAt;
  final String engine;
  final bool isDeterministic;
  final String level;
  final String levelLabel;
  final String goal;
  final String goalLabel;
  final int weeklySessions;
  final int sessionMinutes;
  final int estimatedWeeklyMinutes;
  final List<String> equipment;
  final List<String> avoidedMuscles;
  final List<ProgramDay> days;
  final List<String> restDays;
  final List<String> missingData;
  final List<String> safetyNotes;
  final List<String> rationale;
  final ProgramBasedOn basedOn;

  const AthleteProgram({
    this.id,
    this.version,
    this.status = 'preview',
    this.label,
    this.note,
    this.activatedAt,
    this.generatedAt,
    this.engine = 'rule-based-program-v1',
    this.isDeterministic = true,
    this.level = 'beginner',
    this.levelLabel = 'Débutant',
    this.goal = 'general_wellness',
    this.goalLabel = 'Bien-être général',
    this.weeklySessions = 0,
    this.sessionMinutes = 0,
    this.estimatedWeeklyMinutes = 0,
    this.equipment = const [],
    this.avoidedMuscles = const [],
    this.days = const [],
    this.restDays = const [],
    this.missingData = const [],
    this.safetyNotes = const [],
    this.rationale = const [],
    this.basedOn = const ProgramBasedOn(),
  });

  factory AthleteProgram.fromJson(Map<String, dynamic> json) {
    return AthleteProgram(
      id: json['id']?.toString(),
      version: _asInt(json['version']),
      status: (json['status'] ?? 'preview').toString(),
      label: json['label']?.toString(),
      note: json['note']?.toString(),
      activatedAt: json['activatedAt']?.toString(),
      generatedAt: json['generatedAt']?.toString(),
      engine: (json['engine'] ?? 'rule-based-program-v1').toString(),
      isDeterministic: json['isDeterministic'] != false,
      level: (json['level'] ?? 'beginner').toString(),
      levelLabel: (json['levelLabel'] ?? '').toString(),
      goal: (json['goal'] ?? 'general_wellness').toString(),
      goalLabel: (json['goalLabel'] ?? '').toString(),
      weeklySessions: _asInt(json['weeklySessions']) ?? 0,
      sessionMinutes: _asInt(json['sessionMinutes']) ?? 0,
      estimatedWeeklyMinutes: _asInt(json['estimatedWeeklyMinutes']) ?? 0,
      equipment: _stringList(json['equipment']),
      avoidedMuscles: _stringList(json['avoidedMuscles']),
      days: _asList(json['days'])
          .whereType<Map>()
          .map((e) => ProgramDay.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      restDays: _stringList(json['restDays']),
      missingData: _stringList(json['missingData']),
      safetyNotes: _stringList(json['safetyNotes']),
      rationale: _stringList(json['rationale']),
      basedOn: json['basedOn'] is Map
          ? ProgramBasedOn.fromJson(
              Map<String, dynamic>.from(json['basedOn'] as Map))
          : const ProgramBasedOn(),
    );
  }

  bool get isPreview => status == 'preview';
  bool get isActive => status == 'active';
  bool get usesBodyweightOnly =>
      equipment.length == 1 && equipment.first == 'bodyweight';
}

/// Résumé d'une version conservée dans l'historique.
class ProgramVersionSummary {
  final String id;
  final int version;
  final String label;
  final String status;
  final bool isActive;
  final String? level;
  final int weeklySessions;
  final String? createdAt;
  final String? supersededAt;

  const ProgramVersionSummary({
    required this.id,
    required this.version,
    required this.label,
    this.status = 'active',
    this.isActive = false,
    this.level,
    this.weeklySessions = 0,
    this.createdAt,
    this.supersededAt,
  });

  factory ProgramVersionSummary.fromJson(Map<String, dynamic> json) {
    return ProgramVersionSummary(
      id: (json['id'] ?? '').toString(),
      version: _asInt(json['version']) ?? 0,
      label: (json['label'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      isActive: json['isActive'] == true,
      level: json['level']?.toString(),
      weeklySessions: _asInt(json['weeklySessions']) ?? 0,
      createdAt: json['createdAt']?.toString(),
      supersededAt: json['supersededAt']?.toString(),
    );
  }

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'Active';
      case 'superseded':
        return 'Remplacée';
      case 'preview':
        return 'Aperçu';
      default:
        return status;
    }
  }
}

/// Historique paginé des versions.
class ProgramHistory {
  final List<ProgramVersionSummary> items;
  final int total;
  final int limit;
  final int offset;

  const ProgramHistory({
    this.items = const [],
    this.total = 0,
    this.limit = 20,
    this.offset = 0,
  });

  factory ProgramHistory.fromJson(Map<String, dynamic> json) {
    return ProgramHistory(
      items: _asList(json['items'])
          .whereType<Map>()
          .map((e) =>
              ProgramVersionSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: _asInt(json['total']) ?? 0,
      limit: _asInt(json['limit']) ?? 20,
      offset: _asInt(json['offset']) ?? 0,
    );
  }
}

/// Recommandation d'adaptation indicative (jamais appliquée automatiquement).
class ProgramAdaptation {
  final bool available;
  final String reason;
  final List<String> reasons;
  final int? currentVersion;
  final int plannedWeeklySessions;
  final double observedSessionsPerWeek;
  final double adherencePercent;
  final String recommendation;
  final int suggestedWeeklySessions;
  final String message;
  final bool autoApplied;
  final String disclaimer;

  const ProgramAdaptation({
    this.available = false,
    this.reason = '',
    this.reasons = const [],
    this.currentVersion,
    this.plannedWeeklySessions = 0,
    this.observedSessionsPerWeek = 0,
    this.adherencePercent = 0,
    this.recommendation = '',
    this.suggestedWeeklySessions = 0,
    this.message = '',
    this.autoApplied = false,
    this.disclaimer = '',
  });

  factory ProgramAdaptation.fromJson(Map<String, dynamic> json) {
    return ProgramAdaptation(
      available: json['available'] == true,
      reason: (json['reason'] ?? '').toString(),
      reasons: _stringList(json['reasons']),
      currentVersion: _asInt(json['currentVersion']),
      plannedWeeklySessions: _asInt(json['plannedWeeklySessions']) ?? 0,
      observedSessionsPerWeek: _asDouble(json['observedSessionsPerWeek']) ?? 0,
      adherencePercent: _asDouble(json['adherencePercent']) ?? 0,
      recommendation: (json['recommendation'] ?? '').toString(),
      suggestedWeeklySessions: _asInt(json['suggestedWeeklySessions']) ?? 0,
      message: (json['message'] ?? '').toString(),
      autoApplied: json['autoApplied'] == true,
      disclaimer: (json['disclaimer'] ?? '').toString(),
    );
  }

  String get recommendationLabel {
    switch (recommendation) {
      case 'progress':
        return 'Progression conseillée';
      case 'maintain':
        return 'Maintenir le programme';
      case 'deload':
        return 'Alléger le volume';
      default:
        return recommendation;
    }
  }
}

List<String> _stringList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.map((e) => e.toString()).toList();
}

List<dynamic> _asList(dynamic raw) => raw is List ? raw : const [];

num? _asNum(dynamic raw) {
  if (raw is num) return raw;
  if (raw is String) return num.tryParse(raw.trim());
  return null;
}

int? _asInt(dynamic raw) => _asNum(raw)?.toInt();

double? _asDouble(dynamic raw) => _asNum(raw)?.toDouble();

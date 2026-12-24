class AthleteAssessment {
  final String? id;
  final String level;
  final String levelLabel;
  final String? computedLevel;
  final double score;
  final Map<String, double> dimensions;
  final String programTier;
  final int weeklySessions;
  final int sessionMinutes;
  final String intensity;
  final List<String> explanation;
  final Map<String, dynamic> inputs;
  final String engine;
  final bool isDeterministic;
  final String? previousLevel;
  final String? assessedAt;
  final bool persisted;

  const AthleteAssessment({
    this.id,
    required this.level,
    required this.levelLabel,
    this.computedLevel,
    this.score = 0,
    this.dimensions = const {},
    this.programTier = '',
    this.weeklySessions = 0,
    this.sessionMinutes = 0,
    this.intensity = '',
    this.explanation = const [],
    this.inputs = const {},
    this.engine = 'rule-based-v1',
    this.isDeterministic = true,
    this.previousLevel,
    this.assessedAt,
    this.persisted = false,
  });

  factory AthleteAssessment.fromJson(Map<String, dynamic> json) {
    final dims = <String, double>{};
    if (json['dimensions'] is Map) {
      (json['dimensions'] as Map).forEach((key, value) {
        if (value is num) dims[key.toString()] = value.toDouble();
      });
    }
    final guidance = json['volumeGuidance'] is Map
        ? Map<String, dynamic>.from(json['volumeGuidance'] as Map)
        : const <String, dynamic>{};
    final inputs = json['inputs'] is Map
        ? Map<String, dynamic>.from(json['inputs'] as Map)
        : const <String, dynamic>{};
    final level = (json['level'] ?? 'beginner').toString();
    return AthleteAssessment(
      id: json['id']?.toString(),
      level: level,
      levelLabel: (json['levelLabel'] ??
              const {
                'beginner': 'Débutant',
                'amateur': 'Amateur',
                'intermediate': 'Intermédiaire',
                'advanced': 'Avancé',
                'professional': 'Professionnel',
              }[level] ??
              level)
          .toString(),
      computedLevel: json['computedLevel']?.toString(),
      score: (json['score'] as num?)?.toDouble() ?? 0,
      dimensions: dims,
      programTier: (json['programTier'] ?? '').toString(),
      weeklySessions: (guidance['weeklySessions'] as num?)?.toInt() ?? 0,
      sessionMinutes: (guidance['sessionMinutes'] as num?)?.toInt() ?? 0,
      intensity: (guidance['intensity'] ?? '').toString(),
      explanation: ((json['explanation'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      inputs: inputs,
      engine: (json['engine'] ?? 'rule-based-v1').toString(),
      isDeterministic: json['isDeterministic'] != false,
      previousLevel: json['previousLevel']?.toString(),
      assessedAt: json['assessedAt']?.toString(),
      persisted: json['persisted'] == true,
    );
  }

  static const Map<String, String> dimensionLabels = {
    'experience': 'Expérience',
    'frequency': 'Fréquence',
    'consistency': 'Régularité',
    'volume': 'Volume',
    'goalAlignment': 'Objectifs',
    'capabilities': 'Capacités',
  };

  static const List<String> dimensionKeys = [
    'experience',
    'frequency',
    'consistency',
    'volume',
    'goalAlignment',
    'capabilities',
  ];

  List<String> get dimensionAxisLabels =>
      dimensionKeys.map((k) => dimensionLabels[k] ?? k).toList();

  List<double> get dimensionValues => dimensionKeys
      .map((k) => (dimensions[k] ?? 0).clamp(0, 100).toDouble())
      .toList();

  String get programTierLabel {
    switch (programTier) {
      case 'discovery':
        return 'Découverte';
      case 'foundation':
        return 'Fondations';
      case 'progression':
        return 'Progression';
      case 'performance':
        return 'Performance';
      case 'elite':
        return 'Élite';
      default:
        return programTier;
    }
  }

  String get intensityLabel {
    switch (intensity) {
      case 'light':
        return 'Légère';
      case 'moderate':
        return 'Modérée';
      case 'vigorous':
        return 'Intense';
      default:
        return intensity;
    }
  }

  bool get hasDeclaredCapabilities =>
      inputs['declaredLevel'] != null || inputs['experienceYears'] != null;
}

class ActivityTotals {
  final int sessionsCount;
  final double totalMinutes;
  final double totalCalories;
  final int activeDays;

  const ActivityTotals({
    this.sessionsCount = 0,
    this.totalMinutes = 0,
    this.totalCalories = 0,
    this.activeDays = 0,
  });

  factory ActivityTotals.fromJson(Map<String, dynamic> json) => ActivityTotals(
        sessionsCount: (json['sessionsCount'] as num?)?.toInt() ?? 0,
        totalMinutes: (json['totalMinutes'] as num?)?.toDouble() ?? 0,
        totalCalories: (json['totalCalories'] as num?)?.toDouble() ?? 0,
        activeDays: (json['activeDays'] as num?)?.toInt() ?? 0,
      );
}

class WeeklyActivity {
  final String weekStart;
  final int sessions;
  final double minutes;
  final double calories;

  const WeeklyActivity({
    required this.weekStart,
    this.sessions = 0,
    this.minutes = 0,
    this.calories = 0,
  });

  factory WeeklyActivity.fromJson(Map<String, dynamic> json) => WeeklyActivity(
        weekStart: (json['weekStart'] ?? '').toString(),
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
      );
}

class MonthlyActivity {
  final String month;
  final int sessions;
  final double minutes;
  final double calories;

  const MonthlyActivity({
    required this.month,
    this.sessions = 0,
    this.minutes = 0,
    this.calories = 0,
  });

  factory MonthlyActivity.fromJson(Map<String, dynamic> json) =>
      MonthlyActivity(
        month: (json['month'] ?? '').toString(),
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
      );
}

class ActivityTypeBucket {
  final String type;
  final int count;
  final double minutes;
  final double calories;

  const ActivityTypeBucket({
    required this.type,
    this.count = 0,
    this.minutes = 0,
    this.calories = 0,
  });

  factory ActivityTypeBucket.fromJson(Map<String, dynamic> json) =>
      ActivityTypeBucket(
        type: (json['type'] ?? 'workout').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
      );

  static String typeLabel(String? type) {
    switch (type) {
      case 'run':
        return 'Course';
      case 'walk':
        return 'Marche';
      case 'cycle':
        return 'Vélo';
      case 'mobility':
        return 'Mobilité';
      case 'strength':
        return 'Musculation';
      case 'cardio':
        return 'Cardio';
      case 'workout':
        return 'Entraînement';
      default:
        return 'Autre';
    }
  }
}

class CalendarDayActivity {
  final String date;
  final int sessions;
  final double minutes;
  final int level;

  const CalendarDayActivity({
    required this.date,
    this.sessions = 0,
    this.minutes = 0,
    this.level = 1,
  });

  factory CalendarDayActivity.fromJson(Map<String, dynamic> json) =>
      CalendarDayActivity(
        date: (json['date'] ?? '').toString(),
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        level: (json['level'] as num?)?.toInt() ?? 1,
      );

  DateTime? get parsedDate => DateTime.tryParse(date);
}

class RegularityStats {
  final int weeksTracked;
  final int activeWeeks;
  final double regularityPercent;
  final int currentStreakWeeks;
  final double sessionsPerWeekAvg;

  const RegularityStats({
    this.weeksTracked = 0,
    this.activeWeeks = 0,
    this.regularityPercent = 0,
    this.currentStreakWeeks = 0,
    this.sessionsPerWeekAvg = 0,
  });

  factory RegularityStats.fromJson(Map<String, dynamic> json) =>
      RegularityStats(
        weeksTracked: (json['weeksTracked'] as num?)?.toInt() ?? 0,
        activeWeeks: (json['activeWeeks'] as num?)?.toInt() ?? 0,
        regularityPercent: (json['regularityPercent'] as num?)?.toDouble() ?? 0,
        currentStreakWeeks: (json['currentStreakWeeks'] as num?)?.toInt() ?? 0,
        sessionsPerWeekAvg: (json['sessionsPerWeekAvg'] as num?)?.toDouble() ?? 0,
      );
}

class ActivitySummary {
  final String range;
  final String from;
  final String to;
  final ActivityTotals totals;
  final List<WeeklyActivity> weekly;
  final List<MonthlyActivity> monthly;
  final List<ActivityTypeBucket> byType;
  final List<CalendarDayActivity> calendar;
  final RegularityStats regularity;

  const ActivitySummary({
    this.range = '30d',
    this.from = '',
    this.to = '',
    this.totals = const ActivityTotals(),
    this.weekly = const [],
    this.monthly = const [],
    this.byType = const [],
    this.calendar = const [],
    this.regularity = const RegularityStats(),
  });

  factory ActivitySummary.fromJson(Map<String, dynamic> json) {
    return ActivitySummary(
      range: (json['range'] ?? '30d').toString(),
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      totals: json['totals'] is Map
          ? ActivityTotals.fromJson(Map<String, dynamic>.from(json['totals'] as Map))
          : const ActivityTotals(),
      weekly: ((json['weekly'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => WeeklyActivity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      monthly: ((json['monthly'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => MonthlyActivity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      byType: ((json['byType'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => ActivityTypeBucket.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      calendar: ((json['calendar'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => CalendarDayActivity.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      regularity: json['regularity'] is Map
          ? RegularityStats.fromJson(
              Map<String, dynamic>.from(json['regularity'] as Map))
          : const RegularityStats(),
    );
  }

  factory ActivitySummary.empty() => const ActivitySummary();
}

class AiCapability {
  final String service;
  final String label;
  final String description;
  final String status;
  final bool integrated;
  final String? model;
  final List<String> requiredData;
  final List<String> expectedOutputs;
  final List<String> evaluationData;

  const AiCapability({
    required this.service,
    required this.label,
    required this.description,
    this.status = 'not_integrated',
    this.integrated = false,
    this.model,
    this.requiredData = const [],
    this.expectedOutputs = const [],
    this.evaluationData = const [],
  });

  factory AiCapability.fromJson(Map<String, dynamic> json) => AiCapability(
        service: (json['service'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        status: (json['status'] ?? 'not_integrated').toString(),
        integrated: json['integrated'] == true,
        model: json['model']?.toString(),
        requiredData: ((json['requiredData'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        expectedOutputs: ((json['expectedOutputs'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        evaluationData: ((json['evaluationData'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

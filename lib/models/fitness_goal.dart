import 'athlete_profile.dart';

class GoalEvaluation {
  final bool feasible;
  final bool realistic;
  final double? weeklyRate;
  final String weeklyRateUnit;
  final double? weeksRemaining;
  final double? durationWeeks;
  final String message;
  final List<String> warnings;

  const GoalEvaluation({
    this.feasible = false,
    this.realistic = false,
    this.weeklyRate,
    this.weeklyRateUnit = '',
    this.weeksRemaining,
    this.durationWeeks,
    this.message = '',
    this.warnings = const [],
  });

  factory GoalEvaluation.fromJson(Map<String, dynamic> json) {
    return GoalEvaluation(
      feasible: json['feasible'] == true,
      realistic: json['realistic'] == true,
      weeklyRate: (json['weeklyRate'] as num?)?.toDouble(),
      weeklyRateUnit: (json['weeklyRateUnit'] ?? '').toString(),
      weeksRemaining: (json['weeksRemaining'] as num?)?.toDouble(),
      durationWeeks: (json['durationWeeks'] as num?)?.toDouble(),
      message: (json['message'] ?? '').toString(),
      warnings: ((json['warnings'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class GoalProgressEntry {
  final String date;
  final double? value;
  final double? percent;
  final String? note;
  final String? recordedAt;

  const GoalProgressEntry({
    required this.date,
    this.value,
    this.percent,
    this.note,
    this.recordedAt,
  });

  factory GoalProgressEntry.fromJson(Map<String, dynamic> json) {
    return GoalProgressEntry(
      date: (json['date'] ?? '').toString(),
      value: (json['value'] as num?)?.toDouble(),
      percent: (json['percent'] as num?)?.toDouble(),
      note: json['note']?.toString(),
      recordedAt: json['recordedAt']?.toString(),
    );
  }
}

class FitnessGoal {
  final String id;
  final String type;
  final String typeLabel;
  final String title;
  final String? description;
  final String? startDate;
  final String targetDate;
  final double? startValue;
  final double? currentValue;
  final double? targetValue;
  final String? unit;
  final String status;
  final String effectiveStatus;
  final bool expired;
  final double progressPercent;
  final List<GoalProgressEntry> progressHistory;
  final GoalEvaluation evaluation;
  final String? completedAt;
  final String? createdAt;
  final String? updatedAt;

  const FitnessGoal({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.title,
    this.description,
    this.startDate,
    required this.targetDate,
    this.startValue,
    this.currentValue,
    this.targetValue,
    this.unit,
    this.status = 'active',
    this.effectiveStatus = 'active',
    this.expired = false,
    this.progressPercent = 0,
    this.progressHistory = const [],
    this.evaluation = const GoalEvaluation(),
    this.completedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory FitnessGoal.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? '').toString();
    return FitnessGoal(
      id: (json['id'] ?? '').toString(),
      type: type,
      typeLabel: (json['typeLabel'] ?? AthleteProfile.goalTypeLabel(type))
          .toString(),
      title: (json['title'] ?? '').toString(),
      description: json['description']?.toString(),
      startDate: json['startDate']?.toString(),
      targetDate: (json['targetDate'] ?? '').toString(),
      startValue: (json['startValue'] as num?)?.toDouble(),
      currentValue: (json['currentValue'] as num?)?.toDouble(),
      targetValue: (json['targetValue'] as num?)?.toDouble(),
      unit: json['unit']?.toString(),
      status: (json['status'] ?? 'active').toString(),
      effectiveStatus: (json['effectiveStatus'] ?? json['status'] ?? 'active')
          .toString(),
      expired: json['expired'] == true,
      progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
      progressHistory: ((json['progressHistory'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => GoalProgressEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      evaluation: json['evaluation'] is Map
          ? GoalEvaluation.fromJson(
              Map<String, dynamic>.from(json['evaluation'] as Map))
          : const GoalEvaluation(),
      completedAt: json['completedAt']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  String get statusLabel {
    switch (effectiveStatus) {
      case 'active':
        return 'Actif';
      case 'achieved':
        return 'Atteint';
      case 'paused':
        return 'En pause';
      case 'cancelled':
        return 'Annulé';
      case 'expired':
        return 'Expiré';
      default:
        return effectiveStatus;
    }
  }

  bool get isActive => effectiveStatus == 'active';
  bool get isAchieved => effectiveStatus == 'achieved';
  bool get isPaused => effectiveStatus == 'paused';
  bool get isCancelled => effectiveStatus == 'cancelled';
  bool get isExpired => effectiveStatus == 'expired';

  bool get hasNumericTarget =>
      startValue != null && targetValue != null && unit != null;
}

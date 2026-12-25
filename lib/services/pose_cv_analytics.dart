import 'dart:convert';

class PoseCvError {
  final String code;
  final String label;
  final int count;

  const PoseCvError({required this.code, required this.label, required this.count});
}

class PoseCvSession {
  final String id;
  final String exerciseId;
  final String exerciseName;
  final DateTime startedAt;
  final DateTime endedAt;
  final int repetitions;
  final String source;
  final double? amplitudeDegrees;
  final double? meanRepAmplitudeDegrees;
  final double? qualityScore;
  final String? qualityLabel;
  final double? holdSeconds;
  final double? confidence;
  final int incompleteAttempts;
  final List<PoseCvError> errors;

  const PoseCvSession({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.startedAt,
    required this.endedAt,
    required this.repetitions,
    required this.source,
    this.amplitudeDegrees,
    this.meanRepAmplitudeDegrees,
    this.qualityScore,
    this.qualityLabel,
    this.holdSeconds,
    this.confidence,
    this.incompleteAttempts = 0,
    this.errors = const [],
  });

  double? get effectiveAmplitude => meanRepAmplitudeDegrees ?? amplitudeDegrees;

  double get durationSeconds {
    final value = endedAt.difference(startedAt).inMilliseconds / 1000.0;
    return value.isFinite && value > 0 ? value : 0;
  }

  static double? _number(Object? value) {
    if (value is num && value.isFinite) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null && parsed.isFinite) return parsed;
    }
    return null;
  }

  static List<PoseCvError> _errors(Object? value) {
    if (value is! List) return const [];
    final items = <PoseCvError>[];
    for (final entry in value) {
      if (entry is! Map) continue;
      final code = (entry['code'] ?? '').toString().trim();
      if (code.isEmpty) continue;
      final label = (entry['label'] ?? code).toString().trim();
      final rawCount = entry['count'];
      final count = rawCount is num ? rawCount.toInt() : 1;
      items.add(
        PoseCvError(code: code, label: label, count: count < 1 ? 1 : count),
      );
    }
    return items;
  }

  static PoseCvSession? fromRow(Map<String, Object?> row) {
    final started = DateTime.tryParse((row['startedAt'] ?? '').toString());
    final ended = DateTime.tryParse((row['endedAt'] ?? '').toString());
    if (started == null || ended == null) return null;
    Map<String, dynamic> metrics = const {};
    final rawMetrics = row['metrics'];
    if (rawMetrics is String && rawMetrics.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawMetrics);
        if (decoded is Map) metrics = Map<String, dynamic>.from(decoded);
      } catch (_) {
        metrics = const {};
      }
    } else if (rawMetrics is Map) {
      metrics = Map<String, dynamic>.from(rawMetrics);
    }
    final repetitionsRaw = row['repetitions'];
    final repetitions = repetitionsRaw is num ? repetitionsRaw.toInt() : 0;
    final source = (metrics['source'] ?? 'live').toString();
    return PoseCvSession(
      id: (row['id'] ?? '').toString(),
      exerciseId: (row['exerciseId'] ?? '').toString(),
      exerciseName: (row['exerciseName'] ?? '').toString(),
      startedAt: started.toLocal(),
      endedAt: ended.toLocal(),
      repetitions: repetitions < 0 ? 0 : repetitions,
      source: source,
      amplitudeDegrees: _number(metrics['amplitudeDegrees']),
      meanRepAmplitudeDegrees: _number(metrics['meanRepAmplitudeDegrees']),
      qualityScore: _number(metrics['qualityScore']),
      qualityLabel: metrics['qualityLabel']?.toString(),
      holdSeconds: _number(metrics['holdSeconds']),
      confidence: _number(row['confidence']) ?? _number(metrics['confidence']),
      incompleteAttempts:
          (_number(metrics['incompleteAttempts']) ?? 0).toInt(),
      errors: _errors(metrics['errors']),
    );
  }
}

class PoseCvSummary {
  final int sessions;
  final int repetitions;
  final double holdSeconds;
  final double totalDurationSeconds;
  final double? averageAmplitudeDegrees;
  final double? averageQualityScore;
  final int sessionsWithAmplitude;
  final int sessionsWithQuality;

  const PoseCvSummary({
    required this.sessions,
    required this.repetitions,
    required this.holdSeconds,
    required this.totalDurationSeconds,
    required this.averageAmplitudeDegrees,
    required this.averageQualityScore,
    required this.sessionsWithAmplitude,
    required this.sessionsWithQuality,
  });

  static double? _mean(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static PoseCvSummary fromSessions(List<PoseCvSession> sessions) {
    final amplitudes = [
      for (final session in sessions)
        if (session.effectiveAmplitude != null) session.effectiveAmplitude!,
    ];
    final qualities = [
      for (final session in sessions)
        if (session.qualityScore != null) session.qualityScore!,
    ];
    final amplitudeMean = _mean(amplitudes);
    final qualityMean = _mean(qualities);
    return PoseCvSummary(
      sessions: sessions.length,
      repetitions: sessions.fold(0, (sum, s) => sum + s.repetitions),
      holdSeconds: sessions.fold(0.0, (sum, s) => sum + (s.holdSeconds ?? 0)),
      totalDurationSeconds:
          sessions.fold(0.0, (sum, s) => sum + s.durationSeconds),
      averageAmplitudeDegrees: amplitudeMean == null
          ? null
          : double.parse(amplitudeMean.toStringAsFixed(1)),
      averageQualityScore: qualityMean == null
          ? null
          : double.parse(qualityMean.toStringAsFixed(1)),
      sessionsWithAmplitude: amplitudes.length,
      sessionsWithQuality: qualities.length,
    );
  }
}

class PoseCvAnalytics {
  final List<PoseCvSession> currentSessions;
  final List<PoseCvSession> previousSessions;
  final PoseCvSummary current;
  final PoseCvSummary previous;
  final Map<String, double?> deltaPercent;
  final List<MapEntry<String, int>> errorDistribution;

  const PoseCvAnalytics({
    required this.currentSessions,
    required this.previousSessions,
    required this.current,
    required this.previous,
    required this.deltaPercent,
    required this.errorDistribution,
  });

  static double? _delta(double? current, double? previous) {
    if (current == null || previous == null || previous == 0) return null;
    return double.parse(
      (((current - previous) / previous) * 100).toStringAsFixed(1),
    );
  }

  static PoseCvAnalytics compute(
    List<PoseCvSession> allSessions, {
    int? periodDays,
    DateTime? now,
  }) {
    final sorted = [...allSessions]..sort((a, b) => a.endedAt.compareTo(b.endedAt));
    final reference = now ?? DateTime.now();
    List<PoseCvSession> current;
    List<PoseCvSession> previous;
    if (periodDays == null) {
      current = sorted;
      previous = const [];
    } else {
      final currentStart = reference.subtract(Duration(days: periodDays));
      final previousStart = reference.subtract(Duration(days: periodDays * 2));
      current = sorted
          .where((s) => !s.endedAt.isBefore(currentStart))
          .toList(growable: false);
      previous = sorted
          .where(
            (s) =>
                !s.endedAt.isBefore(previousStart) &&
                s.endedAt.isBefore(currentStart),
          )
          .toList(growable: false);
    }
    final currentSummary = PoseCvSummary.fromSessions(current);
    final previousSummary = PoseCvSummary.fromSessions(previous);
    final errors = <String, int>{};
    for (final session in current) {
      for (final error in session.errors) {
        errors.update(
          error.label,
          (value) => value + error.count,
          ifAbsent: () => error.count,
        );
      }
    }
    final entries = errors.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return PoseCvAnalytics(
      currentSessions: List.unmodifiable(current),
      previousSessions: List.unmodifiable(previous),
      current: currentSummary,
      previous: previousSummary,
      deltaPercent: {
        'sessions': _delta(
          currentSummary.sessions.toDouble(),
          previousSummary.sessions == 0 ? null : previousSummary.sessions.toDouble(),
        ),
        'repetitions': _delta(
          currentSummary.repetitions.toDouble(),
          previousSummary.repetitions == 0
              ? null
              : previousSummary.repetitions.toDouble(),
        ),
        'holdSeconds': _delta(
          currentSummary.holdSeconds,
          previousSummary.holdSeconds,
        ),
        'averageQualityScore': _delta(
          currentSummary.averageQualityScore,
          previousSummary.averageQualityScore,
        ),
        'averageAmplitudeDegrees': _delta(
          currentSummary.averageAmplitudeDegrees,
          previousSummary.averageAmplitudeDegrees,
        ),
      },
      errorDistribution: List.unmodifiable(entries),
    );
  }
}

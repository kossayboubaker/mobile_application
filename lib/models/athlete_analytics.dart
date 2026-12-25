/// Modèles du moteur analytique avancé (Étape 4 — `/api/athlete/analytics`).
///
/// Toutes les valeurs proviennent des historiques réels ; une valeur absente
/// reste `null` (jamais remplacée artificiellement par 0).
class AnalyticsRange {
  final String key;
  final String label;
  final String from;
  final String to;
  final int days;
  final String previousFrom;
  final String previousTo;
  final int tzOffsetMinutes;

  const AnalyticsRange({
    required this.key,
    required this.label,
    required this.from,
    required this.to,
    required this.days,
    required this.previousFrom,
    required this.previousTo,
    required this.tzOffsetMinutes,
  });

  factory AnalyticsRange.fromJson(Map<String, dynamic> json) => AnalyticsRange(
        key: (json['key'] ?? '30d').toString(),
        label: (json['label'] ?? '').toString(),
        from: (json['from'] ?? '').toString(),
        to: (json['to'] ?? '').toString(),
        days: (json['days'] as num?)?.toInt() ?? 0,
        previousFrom: (json['previousFrom'] ?? '').toString(),
        previousTo: (json['previousTo'] ?? '').toString(),
        tzOffsetMinutes: (json['tzOffsetMinutes'] as num?)?.toInt() ?? 0,
      );
}

class AnalyticsKpi {
  final String key;
  final String label;
  final double? value;
  final double? previous;
  final double? delta;
  final double? deltaPercent;
  final String unit;
  final String? category;
  final bool available;

  const AnalyticsKpi({
    required this.key,
    required this.label,
    required this.value,
    required this.previous,
    required this.delta,
    required this.deltaPercent,
    required this.unit,
    required this.category,
    required this.available,
  });

  factory AnalyticsKpi.fromJson(Map<String, dynamic> json) => AnalyticsKpi(
        key: (json['key'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        value: (json['value'] as num?)?.toDouble(),
        previous: (json['previous'] as num?)?.toDouble(),
        delta: (json['delta'] as num?)?.toDouble(),
        deltaPercent: (json['deltaPercent'] as num?)?.toDouble(),
        unit: (json['unit'] ?? '').toString(),
        category: json['category']?.toString(),
        available: json['available'] == true,
      );

  String formattedValue() {
    final v = value;
    if (v == null) return '—';
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1);
  }
}

class AnalyticsWeek {
  final String weekStart;
  final String label;
  final int sessions;
  final double minutes;
  final double calories;
  final int activeDays;

  const AnalyticsWeek({
    required this.weekStart,
    required this.label,
    required this.sessions,
    required this.minutes,
    required this.calories,
    required this.activeDays,
  });

  factory AnalyticsWeek.fromJson(Map<String, dynamic> json) => AnalyticsWeek(
        weekStart: (json['weekStart'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
        activeDays: (json['activeDays'] as num?)?.toInt() ?? 0,
      );
}

class AnalyticsCalendarDay {
  final String date;
  final int weekday;
  final int sessions;
  final double minutes;
  final double calories;
  final int level;

  const AnalyticsCalendarDay({
    required this.date,
    required this.weekday,
    required this.sessions,
    required this.minutes,
    required this.calories,
    required this.level,
  });

  factory AnalyticsCalendarDay.fromJson(Map<String, dynamic> json) =>
      AnalyticsCalendarDay(
        date: (json['date'] ?? '').toString(),
        weekday: (json['weekday'] as num?)?.toInt() ?? 0,
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
        level: (json['level'] as num?)?.toInt() ?? 0,
      );

  DateTime get dateTime => DateTime.tryParse(date) ?? DateTime.now();
}

class AnalyticsSeriesPoint {
  final String date;
  final double value;
  final String unit;
  final bool isEstimated;

  const AnalyticsSeriesPoint({
    required this.date,
    required this.value,
    required this.unit,
    this.isEstimated = false,
  });

  factory AnalyticsSeriesPoint.fromJson(Map<String, dynamic> json) =>
      AnalyticsSeriesPoint(
        date: (json['date'] ?? '').toString(),
        value: (json['value'] as num?)?.toDouble() ?? 0,
        unit: (json['unit'] ?? '').toString(),
        isEstimated: json['isEstimated'] == true,
      );

  DateTime get dateTime => DateTime.tryParse(date) ?? DateTime.now();
}

class AnalyticsTypeSlice {
  final String type;
  final int count;
  final double minutes;
  final double calories;

  const AnalyticsTypeSlice({
    required this.type,
    required this.count,
    required this.minutes,
    required this.calories,
  });

  factory AnalyticsTypeSlice.fromJson(Map<String, dynamic> json) =>
      AnalyticsTypeSlice(
        type: (json['type'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
      );

  String get label => analyticsActivityTypeLabel(type);
}

class AnalyticsIntensitySlice {
  final String intensity;
  final int count;
  final double minutes;

  const AnalyticsIntensitySlice({
    required this.intensity,
    required this.count,
    required this.minutes,
  });

  factory AnalyticsIntensitySlice.fromJson(Map<String, dynamic> json) =>
      AnalyticsIntensitySlice(
        intensity: (json['intensity'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toDouble() ?? 0,
      );

  String get label => analyticsIntensityLabel(intensity);
}

class AnalyticsGoalItem {
  final String id;
  final String title;
  final String type;
  final String typeLabel;
  final String effectiveStatus;
  final double progressPercent;
  final String startDate;
  final String targetDate;
  final int? daysRemaining;
  final double? currentValue;
  final double? startValue;
  final double? targetValue;
  final String? unit;
  final bool realistic;

  const AnalyticsGoalItem({
    required this.id,
    required this.title,
    required this.type,
    required this.typeLabel,
    required this.effectiveStatus,
    required this.progressPercent,
    required this.startDate,
    required this.targetDate,
    required this.daysRemaining,
    required this.currentValue,
    required this.startValue,
    required this.targetValue,
    required this.unit,
    required this.realistic,
  });

  factory AnalyticsGoalItem.fromJson(Map<String, dynamic> json) =>
      AnalyticsGoalItem(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        type: (json['type'] ?? '').toString(),
        typeLabel: (json['typeLabel'] ?? '').toString(),
        effectiveStatus: (json['effectiveStatus'] ?? 'active').toString(),
        progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
        startDate: (json['startDate'] ?? '').toString(),
        targetDate: (json['targetDate'] ?? '').toString(),
        daysRemaining: (json['daysRemaining'] as num?)?.toInt(),
        currentValue: (json['currentValue'] as num?)?.toDouble(),
        startValue: (json['startValue'] as num?)?.toDouble(),
        targetValue: (json['targetValue'] as num?)?.toDouble(),
        unit: json['unit']?.toString(),
        realistic: json['realistic'] == true,
      );
}

class AnalyticsSignal {
  final String key;
  final String label;
  final double? value;
  final String unit;
  final bool available;
  final String source;
  final String note;

  const AnalyticsSignal({
    required this.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.available,
    required this.source,
    required this.note,
  });

  factory AnalyticsSignal.fromJson(Map<String, dynamic> json) => AnalyticsSignal(
        key: (json['key'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        value: (json['value'] as num?)?.toDouble(),
        unit: (json['unit'] ?? '').toString(),
        available: json['available'] == true,
        source: (json['source'] ?? '').toString(),
        note: (json['note'] ?? '').toString(),
      );
}

class AnalyticsLoadPoint {
  final String weekStart;
  final String label;
  final double load;
  final int hardDays;
  final int restDays;

  const AnalyticsLoadPoint({
    required this.weekStart,
    required this.label,
    required this.load,
    required this.hardDays,
    required this.restDays,
  });

  factory AnalyticsLoadPoint.fromJson(Map<String, dynamic> json) =>
      AnalyticsLoadPoint(
        weekStart: (json['weekStart'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        load: (json['load'] as num?)?.toDouble() ?? 0,
        hardDays: (json['hardDays'] as num?)?.toInt() ?? 0,
        restDays: (json['restDays'] as num?)?.toInt() ?? 0,
      );
}

class AnalyticsWeekdayCount {
  final String weekday;
  final int index;
  final int count;

  const AnalyticsWeekdayCount({
    required this.weekday,
    required this.index,
    required this.count,
  });

  factory AnalyticsWeekdayCount.fromJson(Map<String, dynamic> json) =>
      AnalyticsWeekdayCount(
        weekday: (json['weekday'] ?? '').toString(),
        index: (json['index'] as num?)?.toInt() ?? 0,
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class AthleteAnalytics {
  final AnalyticsRange range;
  final String generatedAt;
  final bool activityAvailable;
  final bool measurementsAvailable;
  final bool recoveryAvailable;
  final List<AnalyticsKpi> kpis;
  final Map<String, dynamic> totals;
  final Map<String, dynamic> bodyLatest;
  final List<AnalyticsSeriesPoint> weightSeries;
  final List<AnalyticsSeriesPoint> bmiHistory;
  final Map<String, List<AnalyticsSeriesPoint>> bodySeries;
  final double? weightChangeCurrent;
  final double? weightChangePrevious;
  final List<AnalyticsWeek> weekly;
  final List<AnalyticsWeek> previousWeekly;
  final List<AnalyticsTypeSlice> byType;
  final List<AnalyticsTypeSlice> byTypePrevious;
  final List<AnalyticsIntensitySlice> byIntensity;
  final List<Map<String, dynamic>> scatter;
  final int activeDays;
  final int daysInRange;
  final double regularityPercent;
  final double previousRegularityPercent;
  final double sessionsPerWeekAvg;
  final int currentStreakDays;
  final int longestStreakDays;
  final int absences;
  final List<AnalyticsCalendarDay> calendar;
  final List<AnalyticsWeekdayCount> weekdayDistribution;
  final List<AnalyticsWeek> weeklyActiveDays;
  final Map<String, int> goalCounts;
  final double? averageGoalProgress;
  final List<AnalyticsGoalItem> goals;
  final int restDays;
  final int hardDays;
  final double loadIndex;
  final List<AnalyticsLoadPoint> weeklyLoad;
  final List<AnalyticsSignal> recoverySignals;
  final double? previousSessionsPerWeekAvg;
  final double? previousRegularity;

  const AthleteAnalytics({
    required this.range,
    required this.generatedAt,
    required this.activityAvailable,
    required this.measurementsAvailable,
    required this.recoveryAvailable,
    required this.kpis,
    required this.totals,
    required this.bodyLatest,
    required this.weightSeries,
    required this.bmiHistory,
    required this.bodySeries,
    required this.weightChangeCurrent,
    required this.weightChangePrevious,
    required this.weekly,
    required this.previousWeekly,
    required this.byType,
    required this.byTypePrevious,
    required this.byIntensity,
    required this.scatter,
    required this.activeDays,
    required this.daysInRange,
    required this.regularityPercent,
    required this.previousRegularityPercent,
    required this.sessionsPerWeekAvg,
    required this.currentStreakDays,
    required this.longestStreakDays,
    required this.absences,
    required this.calendar,
    required this.weekdayDistribution,
    required this.weeklyActiveDays,
    required this.goalCounts,
    required this.averageGoalProgress,
    required this.goals,
    required this.restDays,
    required this.hardDays,
    required this.loadIndex,
    required this.weeklyLoad,
    required this.recoverySignals,
    required this.previousSessionsPerWeekAvg,
    required this.previousRegularity,
  });

  static List<Map<String, dynamic>> _maps(dynamic raw) => ((raw as List?) ?? const [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  factory AthleteAnalytics.fromJson(Map<String, dynamic> json) {
    final overview = Map<String, dynamic>.from(json['overview'] as Map? ?? const {});
    final body = Map<String, dynamic>.from(json['body'] as Map? ?? const {});
    final latest = Map<String, dynamic>.from(body['latest'] as Map? ?? const {});
    final training = Map<String, dynamic>.from(json['training'] as Map? ?? const {});
    final consistency = Map<String, dynamic>.from(json['consistency'] as Map? ?? const {});
    final goals = Map<String, dynamic>.from(json['goals'] as Map? ?? const {});
    final distribution = Map<String, dynamic>.from(json['distribution'] as Map? ?? const {});
    final recovery = Map<String, dynamic>.from(json['recovery'] as Map? ?? const {});
    final availability = Map<String, dynamic>.from(json['availability'] as Map? ?? const {});
    final bodySeriesRaw = Map<String, dynamic>.from(body['series'] as Map? ?? const {});
    final goalCountsRaw = Map<String, dynamic>.from(goals['counts'] as Map? ?? const {});

    return AthleteAnalytics(
      range: AnalyticsRange.fromJson(
          Map<String, dynamic>.from(json['range'] as Map? ?? const {})),
      generatedAt: (json['generatedAt'] ?? '').toString(),
      activityAvailable: availability['activity'] == true,
      measurementsAvailable: availability['measurements'] == true,
      recoveryAvailable: availability['recovery'] == true,
      kpis: _maps(overview['kpis']).map(AnalyticsKpi.fromJson).toList(),
      totals: Map<String, dynamic>.from(overview['totals'] as Map? ?? const {}),
      bodyLatest: latest,
      weightSeries: _maps(body['weightSeries']).map(AnalyticsSeriesPoint.fromJson).toList(),
      bmiHistory: _maps(body['bmiHistory']).map(AnalyticsSeriesPoint.fromJson).toList(),
      bodySeries: {
        for (final entry in bodySeriesRaw.entries)
          entry.key: _maps(entry.value).map(AnalyticsSeriesPoint.fromJson).toList(),
      },
      weightChangeCurrent: (body['weightChange'] is Map)
          ? ((body['weightChange'] as Map)['current'] as num?)?.toDouble()
          : null,
      weightChangePrevious: (body['weightChange'] is Map)
          ? ((body['weightChange'] as Map)['previous'] as num?)?.toDouble()
          : null,
      weekly: _maps(training['weekly']).map(AnalyticsWeek.fromJson).toList(),
      previousWeekly:
          _maps(training['previousWeekly']).map(AnalyticsWeek.fromJson).toList(),
      byType: _maps(distribution['byType'] ?? training['byType'])
          .map(AnalyticsTypeSlice.fromJson)
          .toList(),
      byTypePrevious: _maps(training['byTypePrevious'])
          .map(AnalyticsTypeSlice.fromJson)
          .toList(),
      byIntensity: _maps(distribution['byIntensity'] ?? training['byIntensity'])
          .map(AnalyticsIntensitySlice.fromJson)
          .toList(),
      scatter: _maps(training['scatter']),
      activeDays: (consistency['activeDays'] as num?)?.toInt() ?? 0,
      daysInRange: (consistency['daysInRange'] as num?)?.toInt() ?? 0,
      regularityPercent: (consistency['regularityPercent'] as num?)?.toDouble() ?? 0,
      previousRegularityPercent:
          (consistency['previousRegularityPercent'] as num?)?.toDouble() ?? 0,
      previousRegularity: (consistency['previousRegularityPercent'] as num?)?.toDouble(),
      sessionsPerWeekAvg:
          (consistency['sessionsPerWeekAvg'] as num?)?.toDouble() ?? 0,
      previousSessionsPerWeekAvg:
          (consistency['previousSessionsPerWeekAvg'] as num?)?.toDouble(),
      currentStreakDays: (consistency['currentStreakDays'] as num?)?.toInt() ?? 0,
      longestStreakDays: (consistency['longestStreakDays'] as num?)?.toInt() ?? 0,
      absences: (consistency['absences'] as num?)?.toInt() ?? 0,
      calendar: _maps(consistency['calendar']).map(AnalyticsCalendarDay.fromJson).toList(),
      weekdayDistribution: _maps(distribution['byWeekday'] ?? consistency['weekdayDistribution'])
          .map(AnalyticsWeekdayCount.fromJson)
          .toList(),
      weeklyActiveDays:
          _maps(consistency['weeklyActiveDays']).map(AnalyticsWeek.fromJson).toList(),
      goalCounts: {
        for (final entry in goalCountsRaw.entries) entry.key: (entry.value as num?)?.toInt() ?? 0,
      },
      averageGoalProgress: (goals['averageProgressActive'] as num?)?.toDouble(),
      goals: _maps(goals['items']).map(AnalyticsGoalItem.fromJson).toList(),
      restDays: (recovery['restDays'] as num?)?.toInt() ?? 0,
      hardDays: (recovery['hardDays'] as num?)?.toInt() ?? 0,
      loadIndex: (recovery['loadIndex'] as num?)?.toDouble() ?? 0,
      weeklyLoad:
          _maps(recovery['weeklyLoad']).map(AnalyticsLoadPoint.fromJson).toList(),
      recoverySignals:
          _maps(recovery['signals']).map(AnalyticsSignal.fromJson).toList(),
    );
  }

  AnalyticsKpi? kpi(String key) {
    for (final item in kpis) {
      if (item.key == key) return item;
    }
    return null;
  }

  List<AnalyticsSeriesPoint> series(String type) => bodySeries[type] ?? const [];
}

String analyticsActivityTypeLabel(String type) {
  switch (type) {
    case 'workout':
      return 'Séance';
    case 'cardio':
      return 'Cardio';
    case 'strength':
      return 'Force';
    case 'mobility':
      return 'Mobilité';
    case 'walk':
      return 'Marche';
    case 'run':
      return 'Course';
    case 'cycle':
      return 'Vélo';
    default:
      return type.isEmpty ? 'Autre' : type[0].toUpperCase() + type.substring(1);
  }
}

String analyticsIntensityLabel(String intensity) {
  switch (intensity) {
    case 'light':
      return 'Légère';
    case 'moderate':
      return 'Modérée';
    case 'vigorous':
      return 'Vigoureuse';
    default:
      return 'Non renseignée';
  }
}

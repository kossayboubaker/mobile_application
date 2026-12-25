import '../models/athlete_analytics.dart';
import '../models/athlete_classification.dart';
import '../models/athlete_measurement.dart';
import '../models/athlete_profile.dart';
import '../models/fitness_goal.dart';
import 'mongo_api_service.dart';

/// Client des endpoints Phase 3 (profil athlète, mesures, objectifs,
/// classification, activité, interfaces IA) exposés par FastAPI.
class AthleteProfileService {
  const AthleteProfileService();

  static bool get isAvailable => MongoApiService.hasSession;

  // ---------- Profil sportif ----------

  Future<AthleteProfile> getProfile() async {
    final data = await MongoApiService.getJson('/athlete/profile', auth: true);
    return AthleteProfile.fromJson(
      Map<String, dynamic>.from(data['profile'] as Map? ?? const {}),
    );
  }

  Future<AthleteProfile> saveProfile(AthleteProfile profile) async {
    final data = await MongoApiService.putJson(
      '/athlete/profile',
      profile.toApiPayload(),
      auth: true,
    );
    return AthleteProfile.fromJson(
      Map<String, dynamic>.from(data['profile'] as Map? ?? const {}),
    );
  }

  Future<AthleteProfile> patchProfile(Map<String, dynamic> updates) async {
    final data = await MongoApiService.patchJson('/athlete/profile', updates);
    return AthleteProfile.fromJson(
      Map<String, dynamic>.from(data['profile'] as Map? ?? const {}),
    );
  }

  // ---------- Mesures corporelles ----------

  Future<Map<String, dynamic>> submitMeasurementBatch({
    required Map<String, dynamic> values,
    String? measuredDate,
    String source = 'manual',
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'values': values,
      'source': source,
      if (measuredDate != null && measuredDate.isNotEmpty)
        'measuredDate': measuredDate,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    return MongoApiService.postJson(
      '/athlete/measurements/batch',
      body,
      auth: true,
    );
  }

  Future<List<AthleteMeasurement>> listMeasurements({
    String? type,
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await MongoApiService.getJson(
      '/athlete/measurements',
      query: {
        if (type != null && type.isNotEmpty) 'type': type,
        'limit': '$limit',
        'offset': '$offset',
      },
      auth: true,
    );
    return ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => AthleteMeasurement.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> latestMeasurements() async {
    return MongoApiService.getJson('/athlete/measurements/latest', auth: true);
  }

  Future<List<AthleteMeasurement>> measurementSeries({
    required String type,
    String range = '30d',
  }) async {
    final data = await MongoApiService.getJson(
      '/athlete/measurements/series',
      query: {'type': type, 'range': range},
      auth: true,
    );
    return ((data['points'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => AthleteMeasurement.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> deleteMeasurement(String id) async {
    await MongoApiService.deleteJson('/athlete/measurements/$id');
  }

  // ---------- Objectifs ----------

  Future<List<FitnessGoal>> listGoals({String? status}) async {
    final data = await MongoApiService.getJson(
      '/athlete/goals',
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        'limit': '100',
      },
      auth: true,
    );
    return ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => FitnessGoal.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<FitnessGoal> createGoal({
    required String type,
    required String title,
    String? description,
    required String targetDate,
    String? startDate,
    double? startValue,
    double? targetValue,
    String? unit,
  }) async {
    final data = await MongoApiService.postJson(
      '/athlete/goals',
      {
        'type': type,
        'title': title.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'targetDate': targetDate,
        if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
        if (startValue != null) 'startValue': startValue,
        if (targetValue != null) 'targetValue': targetValue,
        if (unit != null && unit.isNotEmpty) 'unit': unit,
      },
      auth: true,
    );
    return FitnessGoal.fromJson(
      Map<String, dynamic>.from(data['goal'] as Map? ?? const {}),
    );
  }

  Future<FitnessGoal> updateGoal(String id, Map<String, dynamic> updates) async {
    final data = await MongoApiService.patchJson('/athlete/goals/$id', updates);
    return FitnessGoal.fromJson(
      Map<String, dynamic>.from(data['goal'] as Map? ?? const {}),
    );
  }

  Future<FitnessGoal> addGoalProgress(
    String id, {
    double? value,
    double? percent,
    String? note,
  }) async {
    final data = await MongoApiService.postJson(
      '/athlete/goals/$id/progress',
      {
        if (value != null) 'value': value,
        if (percent != null) 'percent': percent,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      auth: true,
    );
    return FitnessGoal.fromJson(
      Map<String, dynamic>.from(data['goal'] as Map? ?? const {}),
    );
  }

  Future<FitnessGoal> cancelGoal(String id) async {
    final data = await MongoApiService.postJson(
      '/athlete/goals/$id/cancel',
      const {},
      auth: true,
    );
    return FitnessGoal.fromJson(
      Map<String, dynamic>.from(data['goal'] as Map? ?? const {}),
    );
  }

  // ---------- Moteur analytique avancé (Étape 4) ----------

  Future<AthleteAnalytics> getAnalytics({
    String period = '30d',
    String? from,
    String? to,
    int tzOffsetMinutes = 0,
  }) async {
    final data = await MongoApiService.getJson(
      '/athlete/analytics',
      query: {
        'period': period,
        if (period == 'custom' && from != null && to != null) ...{
          'from': from,
          'to': to,
        },
        'tzOffsetMinutes': '$tzOffsetMinutes',
      },
      auth: true,
    );
    return AthleteAnalytics.fromJson(data);
  }

  Future<List<int>> exportAnalyticsCsv({
    String period = '30d',
    String? from,
    String? to,
    int tzOffsetMinutes = 0,
  }) {
    return MongoApiService.getBytes(
      '/athlete/analytics/export.csv',
      query: {
        'period': period,
        if (period == 'custom' && from != null && to != null) ...{
          'from': from,
          'to': to,
        },
        'tzOffsetMinutes': '$tzOffsetMinutes',
      },
      auth: true,
    );
  }

  // ---------- Classification et activité ----------

  Future<AthleteAssessment> getCurrentAssessment() async {
    final data = await MongoApiService.getJson(
      '/athlete/classification/current',
      auth: true,
    );
    return AthleteAssessment.fromJson(
      Map<String, dynamic>.from(data['assessment'] as Map? ?? const {}),
    );
  }

  Future<AthleteAssessment> evaluateClassification() async {
    final data = await MongoApiService.postJson(
      '/athlete/classification/evaluate',
      const {},
      auth: true,
    );
    return AthleteAssessment.fromJson(
      Map<String, dynamic>.from(data['assessment'] as Map? ?? const {}),
    );
  }

  Future<List<AthleteAssessment>> classificationHistory({int limit = 20}) async {
    final data = await MongoApiService.getJson(
      '/athlete/classification/history',
      query: {'limit': '$limit'},
      auth: true,
    );
    return ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => AthleteAssessment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<ActivitySummary> getActivitySummary({String range = '30d'}) async {
    final data = await MongoApiService.getJson(
      '/athlete/activity/summary',
      query: {'range': range},
      auth: true,
    );
    return ActivitySummary.fromJson(data);
  }

  Future<List<Map<String, dynamic>>> listActivity({
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await MongoApiService.getJson(
      '/athlete/activity',
      query: {'limit': '$limit', 'offset': '$offset'},
      auth: true,
    );
    return ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> addActivity({
    String activityType = 'workout',
    String? performedAt,
    double durationMinutes = 30,
    double? caloriesBurned,
    String? intensity,
    List<String>? muscleGroups,
    String? notes,
  }) async {
    return MongoApiService.postJson(
      '/athlete/activity',
      {
        'activityType': activityType,
        if (performedAt != null) 'performedAt': performedAt,
        'durationMinutes': durationMinutes,
        if (caloriesBurned != null) 'caloriesBurned': caloriesBurned,
        if (intensity != null) 'intensity': intensity,
        if (muscleGroups != null && muscleGroups.isNotEmpty)
          'muscleGroups': muscleGroups,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      auth: true,
    );
  }

  // ---------- Interfaces IA (Phase 3 — non intégrées) ----------

  Future<Map<String, dynamic>> aiCapabilities() async {
    return MongoApiService.getJson('/athlete/ai/capabilities', auth: true);
  }
}

import 'ai_proxy_service.dart';

/// Compatibility wrapper; provider credentials are only used by server-side
/// Edge Functions and are never embedded in the Flutter client.
class GroqService {
  final AiProxyService _proxy = AiProxyService();

  Future<String> calculateCalories(
    List<Map<String, dynamic>> dishesWithPortions,
  ) {
    return _proxy.calculateCalories(dishesWithPortions);
  }

  Future<String> askGymQuestion(String question) {
    return _proxy.askGymQuestion(question);
  }
}

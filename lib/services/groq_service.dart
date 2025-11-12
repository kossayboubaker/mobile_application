import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';

class GroqService {
  static const String _apiKey = 'GROQ_API_KEY_REMOVED_FROM_HISTORY';
  static const String _baseUrl = 'https://api.groq.com/openai/v1';
  static const String _model = 'openai/gpt-oss-20b';

  Future<String> calculateCalories(List<String> dishes) async {
    try {
      final prompt = '''
Calculate the total calories and nutritional information for the following dishes:
${dishes.join(', ')}

Please provide:
1. Total calories for each dish
2. Protein, carbs, and fat breakdown
3. Total combined calories
4. Nutritional advice

Format the response clearly with each dish on a new line.
''';

      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.7,
          'max_tokens': 1024,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        return content ?? 'Unable to calculate calories';
      } else {
        debugPrint('Groq API Error: ${response.statusCode}');
        debugPrint('Response: ${response.body}');
        return 'Error: ${response.statusCode}';
      }
    } catch (e) {
      debugPrint('Groq Service Error: $e');
      return 'Error: Unable to process request - $e';
    }
  }

  Future<String> askGymQuestion(String question) async {
    try {
      final prompt = '''
You are a professional fitness and health expert. Answer the following question about gym, workouts, fitness, health, nutrition, or exercise:

Question: $question

Provide a clear, helpful, and accurate response based on fitness expertise.
''';

      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.7,
          'max_tokens': 2048,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        return content ?? 'Unable to get response';
      } else {
        debugPrint('Groq API Error: ${response.statusCode}');
        debugPrint('Response: ${response.body}');
        return 'Error: ${response.statusCode}';
      }
    } catch (e) {
      debugPrint('Groq Service Error: $e');
      return 'Error: Unable to process request - $e';
    }
  }
}

import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'connectivity_service.dart';
import 'offline_queue_service.dart';

// USAGE DÉVELOPPEMENT UNIQUEMENT — en production, passer par
// AiProxyService/Supabase Edge Functions. Ne jamais embarquer ni distribuer de
// clé API côté client (les clés arrivent via --dart-define et ne doivent être
// définies qu'en développement).
class GroqService {
  // Priorité 1 : OpenRouter (accessible depuis la Tunisie et partout)
  // Priorité 2 : Groq (si GROQ_API_KEY défini)
  // Clés passées via --dart-define ou lues depuis les Edge Functions Supabase
  static const String _openrouterKey =
      String.fromEnvironment('OPENROUTER_API_KEY');
  static const String _groqKey = String.fromEnvironment('GROQ_API_KEY');

  // OpenRouter prioritaire (accessible Tunisie), Groq en fallback
  static String get _apiKey =>
      _openrouterKey.isNotEmpty ? _openrouterKey : _groqKey;
  static String get _baseUrl => _openrouterKey.isNotEmpty
      ? 'https://openrouter.ai/api/v1'
      : 'https://api.groq.com/openai/v1';

  // Modèle gratuit OpenRouter validé : Baidu ERNIE Flash
  // Fallback Groq : llama-3.3-70b-versatile
  static String get _model => _openrouterKey.isNotEmpty
      ? 'baidu/ernie-5.5-flash-preview:free'
      : 'llama-3.3-70b-versatile';

  Future<String> calculateCalories(List<Map<String, dynamic>> dishesWithPortions) async {
    if (!ConnectivityService().isOnline) {
      final entry = OfflineQueueEntry(
        id: const Uuid().v4(),
        type: 'calories',
        payload: jsonEncode({'dishes': dishesWithPortions}),
        createdAt: DateTime.now(),
      );
      await OfflineQueueService().enqueue(entry);
      return 'Vous êtes hors ligne. Votre calcul a été mis en file d\'attente et sera traité dès la connexion rétablie.';
    }

    if (_apiKey.isEmpty) {
      return 'Service IA non configuré. Veuillez contacter l\'administrateur.';
    }

    final dishList = dishesWithPortions
        .map((d) => '${d['name']} (${d['portionG']}g)')
        .join(', ');

    final prompt = '''Tu es un expert en nutrition. Analyse les plats suivants et réponds UNIQUEMENT en JSON valide avec ce format exact :
{
  "plats": [
    {"nom": "...", "portions_g": 100, "kcal": 0, "proteines_g": 0, "glucides_g": 0, "lipides_g": 0}
  ],
  "total_kcal": 0,
  "note": "estimation basée sur les portions indiquées"
}

Plats : $dishList
Réponds uniquement avec le JSON, sans texte avant ni après.''';

    try {
      final content = await _postCaloriesRequest(prompt);
      if (content == null) return _fallbackCalorieEstimate(dishesWithPortions);

      try {
        jsonDecode(content);
        return content;
      } on FormatException {
        debugPrint('Groq JSON parse failed on first attempt, retrying…');
        // Retry once
        final retryContent = await _postCaloriesRequest(prompt);
        if (retryContent == null) return _fallbackCalorieEstimate(dishesWithPortions);
        try {
          jsonDecode(retryContent);
          return retryContent;
        } on FormatException {
          debugPrint('Groq JSON parse failed on retry, using fallback.');
          return _fallbackCalorieEstimate(dishesWithPortions);
        }
      }
    } on TimeoutException {
      debugPrint('Groq Service Timeout: calculateCalories');
      return _fallbackCalorieEstimate(dishesWithPortions);
    } catch (e) {
      debugPrint('Groq Service Error: $e');
      return _fallbackCalorieEstimate(dishesWithPortions);
    }
  }

  /// Performs the HTTP call for calculateCalories.
  /// Returns the message content string on HTTP 200, or null otherwise.
  Future<String?> _postCaloriesRequest(String prompt) async {
    final response = await _postWithRetry(
      Uri.parse('$_baseUrl/chat/completions'),
      {
        'model': _model,
        'messages': [
          {
            'role': 'user',
            'content': prompt,
          }
        ],
        'temperature': 0.3,
        'max_tokens': 2048,
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String?;
    } else {
      debugPrint('Groq API Error: ${response.statusCode}');
      debugPrint('Response: ${response.body}');
      return null;
    }
  }

  Future<String> askGymQuestion(String question) async {
    if (!ConnectivityService().isOnline) {
      final entry = OfflineQueueEntry(
        id: const Uuid().v4(),
        type: 'ask_gym',
        payload: jsonEncode({'question': question}),
        createdAt: DateTime.now(),
      );
      await OfflineQueueService().enqueue(entry);
      return 'Vous êtes hors ligne. Votre question a été mise en file d\'attente et sera traitée dès la connexion rétablie.';
    }

    if (_apiKey.isEmpty) {
      return 'Service IA non configuré. Veuillez contacter l\'administrateur.';
    }

    final prompt = '''Tu es un coach sportif expert. Réponds en français uniquement.
Règles importantes :
- Si la question mentionne une douleur, blessure, grossesse, maladie chronique ou trouble alimentaire : réponds de façon prudente et recommande de consulter un professionnel de santé.
- Ne prescris jamais de médicaments, suppléments dopants ou régimes extrêmes.
- Réponses courtes et structurées (maximum 300 mots).

Question : $question''';

    try {
      final response = await _postWithRetry(
        Uri.parse('$_baseUrl/chat/completions'),
        {
          'model': _model,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'temperature': 0.7,
          'max_tokens': 2048,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        return content ?? _fallbackGymAnswer(question);
      } else {
        debugPrint('Groq API Error: ${response.statusCode}');
        debugPrint('Response: ${response.body}');
        return _fallbackGymAnswer(question);
      }
    } on TimeoutException {
      debugPrint('Groq Service Timeout: askGymQuestion');
      return _fallbackGymAnswer(question);
    } catch (e) {
      debugPrint('Groq Service Error: $e');
      return _fallbackGymAnswer(question);
    }
  }

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $_apiKey',
    'Content-Type': 'application/json',
    if (_openrouterKey.isNotEmpty) ...{
      'HTTP-Referer': 'https://sportenergy.app',
      'X-Title': 'Sport Energy',
    },
  };

  Future<http.Response> _postWithRetry(Uri uri, Map<String, dynamic> body, {int maxAttempts = 3}) async {
    int attempt = 0;
    while (true) {
      attempt++;
      try {
        final response = await http.post(
          uri,
          headers: _headers,
          body: jsonEncode(body),
        ).timeout(const Duration(seconds: 15));
        if (response.statusCode == 200 || response.statusCode == 400 || response.statusCode == 401) return response;
        if (attempt >= maxAttempts) return response;
      } on TimeoutException {
        if (attempt >= maxAttempts) rethrow;
      } catch (e) {
        if (attempt >= maxAttempts) rethrow;
      }
      await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
    }
  }

  String _fallbackCalorieEstimate(List<Map<String, dynamic>> dishesWithPortions) {
    final Map<String, Map<String, int>> approxMacros = {
      'chicken': {'kcal': 165, 'p': 31, 'c': 0, 'f': 4},
      'salmon': {'kcal': 208, 'p': 20, 'c': 0, 'f': 13},
      'beef': {'kcal': 250, 'p': 26, 'c': 0, 'f': 15},
      'turkey': {'kcal': 135, 'p': 30, 'c': 0, 'f': 1},
      'egg': {'kcal': 140, 'p': 12, 'c': 1, 'f': 10},
      'tofu': {'kcal': 152, 'p': 16, 'c': 4, 'f': 9},
      'rice': {'kcal': 215, 'p': 5, 'c': 45, 'f': 2},
      'pasta': {'kcal': 190, 'p': 7, 'c': 38, 'f': 1},
      'potato': {'kcal': 115, 'p': 2, 'c': 27, 'f': 0},
      'oatmeal': {'kcal': 150, 'p': 5, 'c': 27, 'f': 3},
      'bread': {'kcal': 80, 'p': 4, 'c': 14, 'f': 1},
      'quinoa': {'kcal': 222, 'p': 8, 'c': 39, 'f': 4},
      'broccoli': {'kcal': 35, 'p': 3, 'c': 7, 'f': 0},
      'spinach': {'kcal': 25, 'p': 3, 'c': 4, 'f': 0},
      'salad': {'kcal': 45, 'p': 2, 'c': 8, 'f': 0},
      'banana': {'kcal': 105, 'p': 1, 'c': 27, 'f': 0},
      'apple': {'kcal': 95, 'p': 0, 'c': 25, 'f': 0},
      'yogurt': {'kcal': 120, 'p': 12, 'c': 8, 'f': 4},
      'pizza': {'kcal': 285, 'p': 12, 'c': 36, 'f': 10},
      'burger': {'kcal': 450, 'p': 25, 'c': 38, 'f': 22},
      'couscous': {'kcal': 180, 'p': 6, 'c': 36, 'f': 2},
      'brik': {'kcal': 220, 'p': 8, 'c': 18, 'f': 13},
      'lablabi': {'kcal': 160, 'p': 9, 'c': 28, 'f': 2},
      'ojja': {'kcal': 190, 'p': 11, 'c': 10, 'f': 12},
      'chorba': {'kcal': 120, 'p': 8, 'c': 16, 'f': 3},
      'merguez': {'kcal': 300, 'p': 14, 'c': 2, 'f': 26},
      'kefta': {'kcal': 220, 'p': 18, 'c': 5, 'f': 14},
      'harissa': {'kcal': 50, 'p': 2, 'c': 8, 'f': 2},
      'dattes': {'kcal': 140, 'p': 1, 'c': 37, 'f': 0},
      'figue': {'kcal': 100, 'p': 1, 'c': 26, 'f': 0},
      'amande': {'kcal': 175, 'p': 6, 'c': 6, 'f': 15},
      'menthe': {'kcal': 2, 'p': 0, 'c': 0, 'f': 0},
      'grenade': {'kcal': 50, 'p': 0, 'c': 12, 'f': 0},
    };

    int totalKcal = 0;
    int totalP = 0;
    int totalC = 0;
    int totalF = 0;
    final buffer = StringBuffer();
    buffer.writeln('📊 Estimation nutritionnelle (mode local) :\n');

    for (final d in dishesWithPortions) {
      final dish = d['name'] as String;
      final portionG = (d['portionG'] as num).toDouble();
      final lower = dish.toLowerCase();
      Map<String, int> macro = {'kcal': 180, 'p': 10, 'c': 20, 'f': 6};
      for (final entry in approxMacros.entries) {
        if (lower.contains(entry.key)) {
          macro = entry.value;
          break;
        }
      }
      // Scale by actual portion vs 100g reference
      final factor = portionG / 100.0;
      final kcal = (macro['kcal']! * factor).round();
      final p = (macro['p']! * factor).round();
      final c = (macro['c']! * factor).round();
      final f = (macro['f']! * factor).round();
      totalKcal += kcal;
      totalP += p;
      totalC += c;
      totalF += f;
      buffer.writeln(
        '• $dish (${portionG.toStringAsFixed(0)}g) : ~$kcal kcal (P: ${p}g | G: ${c}g | L: ${f}g)',
      );
    }

    buffer.writeln('\n🔥 Total estimé : $totalKcal kcal');
    buffer.writeln('🥩 Protéines : ${totalP}g | 🍞 Glucides : ${totalC}g | 🥑 Lipides : ${totalF}g');
    buffer.writeln('\n💡 Conseil : Pensez à bien vous hydrater (2L+ d\'eau/jour) et à adapter les portions à vos objectifs.');
    buffer.writeln('\n(Note : clé API Groq distante non configurée/expirée, estimation hors ligne affichée.)');
    return buffer.toString();
  }

  String _fallbackGymAnswer(String question) {
    final q = question.toLowerCase();
    if (q.contains('muscul') || q.contains('force') || q.contains('muscle')) {
      return '💪 Conseils Musculation :\n\n'
          '• Privilégiez les exercices polyarticulaires (squat, développé couché, soulevé de terre, tractions).\n'
          '• Travaillez en surcharge progressive (3 à 4 séries de 8 à 12 répétitions, 60 à 90s de repos).\n'
          '• Visez 1,6 à 2,0 g de protéines par kg de poids de corps et 7 à 9h de sommeil.';
    } else if (q.contains('cardio') || q.contains('endurance') || q.contains('cour')) {
      return '🏃 Conseils Cardio :\n\n'
          '• Combinez 2 séances d\'endurance fondamentale (zone 2, 30-45 min) avec 1 séance HIIT par semaine.\n'
          '• Augmentez le volume de 10 % maximum par semaine pour éviter les blessures.';
    } else if (q.contains('nutri') || q.contains('aliment') || q.contains('poids') || q.contains('calorie')) {
      return '🥗 Conseils Nutrition :\n\n'
          '• Pour perdre du poids : déficit modéré de 300 à 500 kcal/jour tout en maintenant les protéines.\n'
          '• Pour prendre de la masse : surplus de 250 à 350 kcal/jour avec glucides complexes avant/après l\'effort.\n'
          '• Hydratation recommandée : 35 ml d\'eau par kg de poids corporel.';
    } else if (q.contains('récup') || q.contains('sommeil') || q.contains('repos')) {
      return '😴 Conseils Récupération :\n\n'
          '• Dormez 7 à 9 heures par nuit et prévoyez 48h de repos par groupe musculaire.\n'
          '• Intégrez des étirements légers, de la mobilité et une bonne hydratation.';
    }
    return '🏋️ Conseil Sport Energy :\n\n'
        '• Échauffez-vous 8 à 10 minutes avant chaque séance.\n'
        '• Priorisez la technique d\'exécution avant d\'augmenter la charge.\n'
        '• Restez régulier (3 à 5 séances par semaine) et combinez entraînement, nutrition équilibrée et récupération.\n\n'
        '(Note : mode hors ligne actif — vérifiez la clé API Groq pour des réponses personnalisées en direct.)';
  }
}

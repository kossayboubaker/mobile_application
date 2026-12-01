import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service singleton d'accès à Supabase.
/// Initialisation appelée dans main() avant runApp().
///
/// Variables requises via --dart-define :
///   SUPABASE_URL=https://xxxx.supabase.co
///   SUPABASE_ANON_KEY=your_publishable_key
class SupabaseService {
  static const String _supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static bool get isConfigured =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

  /// Initialise Supabase. Doit être appelé avant runApp().
  static Future<void> initialize() async {
    if (!isConfigured) {
      debugPrint('[SupabaseService] SUPABASE_URL ou SUPABASE_ANON_KEY manquants.'
          ' Mode local uniquement actif.');
      return;
    }
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
    debugPrint('[SupabaseService] Supabase initialisé avec succès.');
  }

  /// Accès au client Supabase (null si non configuré).
  static SupabaseClient? get client {
    if (!isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Utilisateur Supabase actuellement connecté.
  static User? get currentUser => client?.auth.currentUser;

  /// Vrai si un utilisateur est connecté côté Supabase.
  static bool get hasSession => currentUser != null;
}

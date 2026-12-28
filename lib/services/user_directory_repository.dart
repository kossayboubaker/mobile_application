import '../models/utilisateur.dart';
import 'mongo_api_service.dart';

/// Loads public profiles (coaches, nutritionists, doctors, athletes) from the
/// MongoDB API so role screens never rely on the single cached local account.
class UserDirectoryRepository {
  const UserDirectoryRepository();

  Future<List<Utilisateur>> fetchByRole(String? role) async {
    final data = await MongoApiService.getJson(
      '/users/directory',
      query: {if (role != null && role.trim().isNotEmpty) 'role': role.trim()},
      auth: true,
    );
    final items = data['items'];
    if (items is! List) {
      throw const FormatException('Annuaire utilisateurs invalide.');
    }
    return items
        .whereType<Map>()
        .map((json) => Utilisateur.fromApiJson(Map<String, dynamic>.from(json)))
        .toList(growable: false);
  }
}

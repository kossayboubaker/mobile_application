import '../models/publication.dart';
import 'mongo_api_service.dart';

class PublicationService {
  static final PublicationService _instance = PublicationService._internal();
  factory PublicationService() => _instance;
  PublicationService._internal();

  Future<List<Publication>> fetchFeed({
    int limit = 30,
    int offset = 0,
    String? query,
  }) async {
    final data = await MongoApiService.getJson(
      '/publications',
      query: {
        'limit': '$limit',
        'offset': '$offset',
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
      auth: true,
    );
    final items = data['items'];
    if (items is! List) {
      throw const FormatException('Flux de publications invalide.');
    }
    return items
        .whereType<Map>()
        .map((json) => Publication.fromJson(Map<String, dynamic>.from(json)))
        .toList(growable: false);
  }

  Future<Publication> create({
    required String content,
    List<String> tags = const [],
    String? imageUrl,
  }) async {
    final data = await MongoApiService.postJson(
      '/publications',
      {
        'content': content,
        'tags': tags,
        if (imageUrl != null && imageUrl.trim().isNotEmpty)
          'imageUrl': imageUrl.trim(),
      },
      auth: true,
    );
    final raw = data['publication'];
    if (raw is! Map) {
      throw const FormatException('Publication créée invalide.');
    }
    return Publication.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<(int, bool)> toggleLike(String publicationId) async {
    final data = await MongoApiService.postJson(
      '/publications/$publicationId/like',
      const {},
      auth: true,
    );
    return (
      (data['likesCount'] as num?)?.toInt() ?? 0,
      data['liked'] == true,
    );
  }

  Future<List<PublicationComment>> fetchComments(String publicationId) async {
    final data = await MongoApiService.getJson(
      '/publications/$publicationId/comments',
    );
    final items = data['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((json) =>
            PublicationComment.fromJson(Map<String, dynamic>.from(json)))
        .toList(growable: false);
  }

  Future<PublicationComment> addComment(
    String publicationId,
    String text,
  ) async {
    final data = await MongoApiService.postJson(
      '/publications/$publicationId/comments',
      {'text': text},
      auth: true,
    );
    final raw = data['comment'];
    if (raw is! Map) {
      throw const FormatException('Commentaire invalide.');
    }
    return PublicationComment.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> delete(String publicationId) async {
    await MongoApiService.deleteJson('/publications/$publicationId', auth: true);
  }
}

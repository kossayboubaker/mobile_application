class PublicationComment {
  final String id;
  final String authorName;
  final String authorRole;
  final String text;
  final DateTime createdAt;

  const PublicationComment({
    required this.id,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.createdAt,
  });

  factory PublicationComment.fromJson(Map<String, dynamic> json) {
    return PublicationComment(
      id: json['id']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'Sport Energy',
      authorRole: json['authorRole']?.toString() ?? 'Athlete',
      text: json['text']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class Publication {
  final String id;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String content;
  final String? imageUrl;
  final String? workoutId;
  final List<String> tags;
  final int likesCount;
  final bool likedByMe;
  final int commentsCount;
  final DateTime createdAt;
  final bool canDelete;

  const Publication({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.content,
    this.imageUrl,
    this.workoutId,
    required this.tags,
    required this.likesCount,
    required this.likedByMe,
    required this.commentsCount,
    required this.createdAt,
    required this.canDelete,
  });

  factory Publication.fromJson(Map<String, dynamic> json) {
    return Publication(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'Sport Energy',
      authorRole: json['authorRole']?.toString() ?? 'Athlete',
      content: json['content']?.toString() ?? '',
      imageUrl: json['imageUrl'] as String?,
      workoutId: json['workoutId'] as String?,
      tags: (json['tags'] as List? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      likedByMe: json['likedByMe'] == true,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      canDelete: json['canDelete'] == true,
    );
  }

  Publication copyWith({
    int? likesCount,
    bool? likedByMe,
    int? commentsCount,
  }) {
    return Publication(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorRole: authorRole,
      content: content,
      imageUrl: imageUrl,
      workoutId: workoutId,
      tags: tags,
      likesCount: likesCount ?? this.likesCount,
      likedByMe: likedByMe ?? this.likedByMe,
      commentsCount: commentsCount ?? this.commentsCount,
      createdAt: createdAt,
      canDelete: canDelete,
    );
  }
}

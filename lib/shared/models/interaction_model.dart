class CommentModel {
  final int id;
  final int memoryId;
  final int userId;
  final String content;
  final String authorName;
  final String authorUsername;
  final String? authorAvatarUrl;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.memoryId,
    required this.userId,
    required this.content,
    required this.authorName,
    required this.authorUsername,
    this.authorAvatarUrl,
    required this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      memoryId: json['memory_id'] is int ? json['memory_id'] : int.tryParse(json['memory_id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      content: json['content'] ?? '',
      authorName: json['display_name'] ?? json['author_name'] ?? json['username'] ?? 'Companion',
      authorUsername: json['username'] ?? '',
      authorAvatarUrl: json['avatar_url'] ?? json['author_avatar_url'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class ReactionModel {
  final int id;
  final int memoryId;
  final int userId;
  final String reactionType; // e.g. 'heart', 'warmth', 'resonance', 'star'
  final DateTime createdAt;

  ReactionModel({
    required this.id,
    required this.memoryId,
    required this.userId,
    required this.reactionType,
    required this.createdAt,
  });

  factory ReactionModel.fromJson(Map<String, dynamic> json) {
    return ReactionModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      memoryId: json['memory_id'] is int ? json['memory_id'] : int.tryParse(json['memory_id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      reactionType: json['reaction_type'] ?? 'heart',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

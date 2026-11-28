class StoryModel {
  final int id;
  final int userId;
  final String imageUrl;
  final String? caption;
  final bool isViewed;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final DateTime expiresAt;
  final DateTime createdAt;

  StoryModel({
    required this.id,
    required this.userId,
    required this.imageUrl,
    this.caption,
    required this.isViewed,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.expiresAt,
    required this.createdAt,
  });

  factory StoryModel.fromJson(Map<String, dynamic> json) {
    return StoryModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      imageUrl: json['image_url'] ?? '',
      caption: json['caption'],
      isViewed: json['is_viewed'] == 1 || json['is_viewed'] == true,
      username: json['username'] ?? '',
      displayName: json['display_name'] ?? '',
      avatarUrl: json['avatar_url'],
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class StoryGroupModel {
  final int userId;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final List<StoryModel> stories;
  final bool hasUnseen;

  StoryGroupModel({
    required this.userId,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.stories,
    required this.hasUnseen,
  });

  factory StoryGroupModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;
    final storiesJson = json['stories'] as List? ?? [];
    return StoryGroupModel(
      userId: user['id'] is int ? user['id'] : int.tryParse(user['id'].toString()) ?? 0,
      username: user['username'] ?? '',
      displayName: user['display_name'] ?? '',
      avatarUrl: user['avatar_url'],
      stories: storiesJson.map((s) => StoryModel.fromJson(s as Map<String, dynamic>)).toList(),
      hasUnseen: json['has_unseen'] == true || json['has_unseen'] == 1,
    );
  }
}

import 'package:intl/intl.dart';

class MediaItem {
  final int? id;
  final String url;
  final String mediaType; // 'image' or 'video'
  final String? caption;

  MediaItem({
    this.id,
    required this.url,
    required this.mediaType,
    this.caption,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['id'],
      url: json['url'] ?? '',
      mediaType: json['media_type'] ?? json['mediaType'] ?? 'image',
      caption: json['caption'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'url': url,
      'media_type': mediaType,
      'caption': caption,
    };
  }
}

class MemoryModel {
  final int id;
  final int userId;
  final String title;
  final String description;
  final DateTime memoryDate;
  final String? location;
  final String visibility; // 'private', 'companions', 'shared'
  final List<String> tags;
  final List<MediaItem> media;
  final String? authorDisplayName;
  final String? authorUsername;
  final String? authorAvatarUrl;
  final int commentsCount;
  final int reactionsCount;
  final String? userReaction; // reaction emoji/type from current user
  final DateTime createdAt;
  final DateTime? updatedAt;

  MemoryModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.memoryDate,
    this.location,
    this.visibility = 'private',
    this.tags = const [],
    this.media = const [],
    this.authorDisplayName,
    this.authorUsername,
    this.authorAvatarUrl,
    this.commentsCount = 0,
    this.reactionsCount = 0,
    this.userReaction,
    required this.createdAt,
    this.updatedAt,
  });

  /// Unique reference identifier: e.g. [MEM-042] • 13 NOV 2026
  String get archivalIdentifier {
    final code = 'MEM-${id.toString().padLeft(3, '0')}';
    final dateStr = DateFormat('dd MMM yyyy').format(memoryDate).toUpperCase();
    return '[$code] • $dateStr';
  }

  String get shortRefCode => 'MEM-${id.toString().padLeft(3, '0')}';

  factory MemoryModel.fromJson(Map<String, dynamic> json) {
    List<String> parsedTags = [];
    if (json['tags'] is List) {
      parsedTags = (json['tags'] as List).map((e) => e.toString()).toList();
    } else if (json['tags'] is String && (json['tags'] as String).isNotEmpty) {
      parsedTags = (json['tags'] as String)
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    List<MediaItem> parsedMedia = [];
    if (json['media'] is List) {
      parsedMedia = (json['media'] as List)
          .map((m) => MediaItem.fromJson(m as Map<String, dynamic>))
          .toList();
    }

    return MemoryModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int
          ? json['user_id']
          : int.tryParse(json['user_id']?.toString() ?? '0') ?? 0,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      memoryDate: json['memory_date'] != null
          ? DateTime.tryParse(json['memory_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      location: json['location'],
      visibility: json['visibility'] ?? 'private',
      tags: parsedTags,
      media: parsedMedia,
      authorDisplayName: json['author_display_name'] ?? json['authorDisplayName'],
      authorUsername: json['author_username'] ?? json['authorUsername'],
      authorAvatarUrl: json['author_avatar_url'] ?? json['authorAvatarUrl'],
      commentsCount: json['comments_count'] ?? json['commentsCount'] ?? 0,
      reactionsCount: json['reactions_count'] ?? json['reactionsCount'] ?? 0,
      userReaction: json['user_reaction'] ?? json['userReaction'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'memory_date': memoryDate.toIso8601String(),
      'location': location,
      'visibility': visibility,
      'tags': tags,
      'media': media.map((m) => m.toJson()).toList(),
      'comments_count': commentsCount,
      'reactions_count': reactionsCount,
      'user_reaction': userReaction,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class JournalEntryModel {
  final int id;
  final int userId;
  final String title;
  final String content;
  final String? mood;
  final String? imageUrl;
  final bool isPrivate;
  final bool isDraft;
  final String sharingType; // 'private', 'friends', 'selected'
  final List<dynamic>? sharedWith;
  final String? authorUsername;
  final String? authorDisplayName;
  final String? authorAvatarUrl;
  final DateTime entryDate;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isSynced; // Local offline indicator
  final Map<String, int> reactionCounts;
  final String? userReaction;

  JournalEntryModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.mood,
    this.imageUrl,
    this.isPrivate = true,
    this.isDraft = false,
    this.sharingType = 'private',
    this.sharedWith,
    this.authorUsername,
    this.authorDisplayName,
    this.authorAvatarUrl,
    required this.entryDate,
    required this.createdAt,
    this.updatedAt,
    this.isSynced = true,
    this.reactionCounts = const {},
    this.userReaction,
  });

  factory JournalEntryModel.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['reaction_counts'];
    final Map<String, int> parsedCounts = {};
    if (rawCounts is Map) {
      rawCounts.forEach((k, v) {
        parsedCounts[k.toString()] = (v is int) ? v : int.tryParse(v.toString()) ?? 0;
      });
    }

    return JournalEntryModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      mood: json['mood'],
      imageUrl: json['image_url'],
      isPrivate: json['is_private'] == 1 || json['is_private'] == true,
      isDraft: json['is_draft'] == 1 || json['is_draft'] == true,
      sharingType: json['sharing_type'] ?? (json['is_private'] == 0 ? 'friends' : 'private'),
      sharedWith: json['shared_with'] as List<dynamic>?,
      authorUsername: json['author_username'],
      authorDisplayName: json['author_display_name'],
      authorAvatarUrl: json['author_avatar_url'],
      entryDate: json['entry_date'] != null
          ? DateTime.tryParse(json['entry_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      isSynced: json['is_synced'] != false,
      reactionCounts: parsedCounts,
      userReaction: json['user_reaction']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'content': content,
      'mood': mood,
      'image_url': imageUrl,
      'is_private': isPrivate ? 1 : 0,
      'is_draft': isDraft ? 1 : 0,
      'sharing_type': sharingType,
      'shared_with': sharedWith,
      'author_username': authorUsername,
      'author_display_name': authorDisplayName,
      'author_avatar_url': authorAvatarUrl,
      'entry_date': entryDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'is_synced': isSynced,
    };
  }

  JournalEntryModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? content,
    String? mood,
    String? imageUrl,
    bool? isPrivate,
    bool? isDraft,
    String? sharingType,
    List<dynamic>? sharedWith,
    DateTime? entryDate,
    bool? isSynced,
  }) {
    return JournalEntryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      mood: mood ?? this.mood,
      imageUrl: imageUrl ?? this.imageUrl,
      isPrivate: isPrivate ?? this.isPrivate,
      isDraft: isDraft ?? this.isDraft,
      sharingType: sharingType ?? this.sharingType,
      sharedWith: sharedWith ?? this.sharedWith,
      authorUsername: authorUsername,
      authorDisplayName: authorDisplayName,
      authorAvatarUrl: authorAvatarUrl,
      entryDate: entryDate ?? this.entryDate,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  String get shortRefCode => 'JRN-${id.toString().padLeft(3, '0')}';
}

class UserModel {
  final int id;
  final String username;
  final String email;
  final String displayName;
  final String? bio;
  final String? avatarUrl;
  final DateTime createdAt;
  final int memoryCount;
  final int companionCount;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    this.bio,
    this.avatarUrl,
    required this.createdAt,
    this.memoryCount = 0,
    this.companionCount = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      displayName: json['display_name'] ?? json['displayName'] ?? json['username'] ?? '',
      bio: json['bio'],
      avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      memoryCount: json['memory_count'] ?? json['memoryCount'] ?? 0,
      companionCount: json['companion_count'] ?? json['companionCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'display_name': displayName,
      'bio': bio,
      'avatar_url': avatarUrl,
      'created_at': createdAt.toIso8601String(),
      'memory_count': memoryCount,
      'companion_count': companionCount,
    };
  }

  UserModel copyWith({
    String? displayName,
    String? bio,
    String? avatarUrl,
    int? memoryCount,
    int? companionCount,
  }) {
    return UserModel(
      id: id,
      username: username,
      email: email,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt,
      memoryCount: memoryCount ?? this.memoryCount,
      companionCount: companionCount ?? this.companionCount,
    );
  }
}

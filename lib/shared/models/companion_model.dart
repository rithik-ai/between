import 'user_model.dart';

class CompanionModel {
  final int id;
  final int userId;
  final int companionId;
  final UserModel companionUser;
  final DateTime createdAt;

  CompanionModel({
    required this.id,
    required this.userId,
    required this.companionId,
    required this.companionUser,
    required this.createdAt,
  });

  factory CompanionModel.fromJson(Map<String, dynamic> json) {
    return CompanionModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] : int.tryParse(json['user_id'].toString()) ?? 0,
      companionId: json['companion_id'] is int
          ? json['companion_id']
          : int.tryParse(json['companion_id'].toString()) ?? 0,
      companionUser: json['user'] != null
          ? UserModel.fromJson(json['user'])
          : UserModel(
              id: json['companion_id'] ?? 0,
              username: json['username'] ?? '',
              email: json['email'] ?? '',
              displayName: json['display_name'] ?? json['username'] ?? '',
              bio: json['bio'],
              avatarUrl: json['avatar_url'],
              createdAt: DateTime.now(),
            ),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CompanionRequestModel {
  final int id;
  final int senderId;
  final int receiverId;
  final String status; // 'pending', 'accepted', 'rejected'
  final UserModel? sender;
  final UserModel? receiver;
  final DateTime createdAt;

  CompanionRequestModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.status,
    this.sender,
    this.receiver,
    required this.createdAt,
  });

  factory CompanionRequestModel.fromJson(Map<String, dynamic> json) {
    return CompanionRequestModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      senderId: json['sender_id'] is int
          ? json['sender_id']
          : int.tryParse(json['sender_id'].toString()) ?? 0,
      receiverId: json['receiver_id'] is int
          ? json['receiver_id']
          : int.tryParse(json['receiver_id'].toString()) ?? 0,
      status: json['status'] ?? 'pending',
      sender: json['sender'] != null ? UserModel.fromJson(json['sender']) : null,
      receiver: json['receiver'] != null ? UserModel.fromJson(json['receiver']) : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

import 'package:intl/intl.dart';

class JournalEntryModel {
  final int id;
  final int userId;
  final String title;
  final String content;
  final String mood;
  final bool isDraft;
  final bool isPrivate;
  final DateTime entryDate;
  final DateTime createdAt;
  final DateTime? updatedAt;

  JournalEntryModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.mood,
    this.isDraft = false,
    this.isPrivate = true,
    required this.entryDate,
    required this.createdAt,
    this.updatedAt,
  });

  String get archivalIdentifier {
    final code = 'JRN-${id.toString().padLeft(3, '0')}';
    final dateStr = DateFormat('dd MMM yyyy').format(entryDate).toUpperCase();
    return '[$code] • $dateStr';
  }

  factory JournalEntryModel.fromJson(Map<String, dynamic> json) {
    return JournalEntryModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int
          ? json['user_id']
          : int.tryParse(json['user_id']?.toString() ?? '0') ?? 0,
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      mood: json['mood'] ?? 'Reflective',
      isDraft: json['is_draft'] == 1 || json['is_draft'] == true || json['isDraft'] == true,
      isPrivate: json['is_private'] == null ? true : (json['is_private'] == 1 || json['is_private'] == true),
      entryDate: json['entry_date'] != null
          ? DateTime.tryParse(json['entry_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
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
      'content': content,
      'mood': mood,
      'is_draft': isDraft,
      'is_private': isPrivate,
      'entry_date': entryDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/journal_entry_model.dart';

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return JournalRepository(client);
});

class JournalRepository {
  final ApiClient _client;
  static const String _offlineEntriesKey = 'offline_journal_entries_cache';
  static const String _pendingSyncKey = 'pending_journal_sync_queue';

  JournalRepository(this._client);

  /// Local caching & offline queue helpers
  Future<List<JournalEntryModel>> _getCachedEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_offlineEntriesKey);
      if (data == null) return [];
      final list = jsonDecode(data) as List;
      return list.map((j) => JournalEntryModel.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCachedEntries(List<JournalEntryModel> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = jsonEncode(entries.map((e) => e.toJson()).toList());
      await prefs.setString(_offlineEntriesKey, data);
    } catch (_) {}
  }

  Future<void> _addToPendingSync(Map<String, dynamic> pendingAction) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_pendingSyncKey);
      List<dynamic> queue = existing != null ? jsonDecode(existing) : [];
      queue.add(pendingAction);
      await prefs.setString(_pendingSyncKey, jsonEncode(queue));
    } catch (_) {}
  }

  /// Automatically sync pending offline entries when connectivity is restored
  Future<void> syncPendingEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_pendingSyncKey);
      if (existing == null) return;
      List<dynamic> queue = jsonDecode(existing);
      if (queue.isEmpty) return;

      List<dynamic> remaining = [];
      for (final action in queue) {
        try {
          if (action['type'] == 'create') {
            await _client.post('journal', body: action['data']);
          } else if (action['type'] == 'update') {
            await _client.put('journal/${action['id']}', body: action['data']);
          } else if (action['type'] == 'delete') {
            await _client.delete('journal/${action['id']}');
          }
        } catch (e) {
          remaining.add(action);
        }
      }

      if (remaining.isEmpty) {
        await prefs.remove(_pendingSyncKey);
      } else {
        await prefs.setString(_pendingSyncKey, jsonEncode(remaining));
      }
    } catch (_) {}
  }

  Future<List<JournalEntryModel>> getEntries({
    String? search,
    String? mood,
    bool? isDraft,
    DateTime? date,
  }) async {
    // Try syncing any pending changes first
    syncPendingEntries().ignore();

    final query = <String, String>{};
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (mood != null && mood.isNotEmpty) query['mood'] = mood;
    if (isDraft != null) query['is_draft'] = isDraft ? '1' : '0';
    if (date != null) query['date'] = date.toIso8601String().split('T').first;

    try {
      final response = await _client.get('journal', query: query);
      final list = response['entries'] as List? ?? [];
      final entries = list.map((json) => JournalEntryModel.fromJson(json as Map<String, dynamic>)).toList();
      // Cache latest entries locally for offline viewing
      await _saveCachedEntries(entries);
      return entries;
    } catch (e) {
      // Offline fallback: load from cached persistent local storage
      final cached = await _getCachedEntries();
      if (cached.isNotEmpty) {
        return cached;
      }
      rethrow;
    }
  }

  Future<List<JournalEntryModel>> getSharedWithMe() async {
    try {
      final response = await _client.get('journal/shared');
      final list = response['entries'] as List? ?? [];
      return list.map((json) => JournalEntryModel.fromJson(json as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<JournalEntryModel> getEntryById(int id) async {
    try {
      final response = await _client.get('journal/$id');
      return JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
    } catch (e) {
      final cached = await _getCachedEntries();
      final match = cached.firstWhere((element) => element.id == id, orElse: () => throw e);
      return match;
    }
  }

  Future<JournalEntryModel> createEntry({
    required String title,
    required String content,
    String? mood,
    bool isPrivate = true,
    bool isDraft = false,
    String sharingType = 'private',
    List<int>? sharedWithIds,
    DateTime? entryDate,
    dynamic imageFile, // File on mobile/desktop, XFile or Uint8List on web
  }) async {
    final fields = <String, String>{
      'title': title,
      'content': content,
      if (mood != null) 'mood': mood,
      'is_private': sharingType == 'private' ? '1' : '0',
      'is_draft': isDraft ? '1' : '0',
      'sharing_type': sharingType,
      if (sharedWithIds != null) 'shared_with_ids': jsonEncode(sharedWithIds),
      'entry_date': (entryDate ?? DateTime.now()).toIso8601String(),
    };

    try {
      dynamic response;
      if (imageFile != null) {
        http.MultipartFile multipartFile;
        if (kIsWeb) {
          final bytes = await imageFile.readAsBytes();
          final rawName = (imageFile.name is String && (imageFile.name as String).isNotEmpty)
              ? imageFile.name as String
              : 'thought_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
          final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
          multipartFile = http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: rawName,
            contentType: MediaType('image', subType),
          );
        } else {
          final path = imageFile is File ? imageFile.path : imageFile.path;
          final ext = path.contains('.') ? path.split('.').last.toLowerCase() : 'jpg';
          final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
          multipartFile = await http.MultipartFile.fromPath(
            'image',
            path,
            contentType: MediaType('image', subType),
          );
        }
        response = await _client.uploadFiles('journal', fields: fields, files: [multipartFile]);
      } else {
        response = await _client.post('journal', body: {
          'title': title,
          'content': content,
          if (mood != null) 'mood': mood,
          'is_private': sharingType == 'private' ? 1 : 0,
          'is_draft': isDraft ? 1 : 0,
          'sharing_type': sharingType,
          if (sharedWithIds != null) 'shared_with_ids': sharedWithIds,
          'entry_date': (entryDate ?? DateTime.now()).toIso8601String(),
        });
      }
      final created = JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
      
      // Update local cache
      final cached = await _getCachedEntries();
      await _saveCachedEntries([created, ...cached]);
      return created;
    } catch (e) {
      // OFFLINE SAVE: Never silently discard! Save locally with temporary ID and queue for sync
      final tempId = DateTime.now().millisecondsSinceEpoch * -1;
      final offlineEntry = JournalEntryModel(
        id: tempId,
        userId: 0,
        title: title,
        content: content,
        mood: mood,
        isPrivate: sharingType == 'private',
        isDraft: isDraft,
        sharingType: sharingType,
        entryDate: entryDate ?? DateTime.now(),
        createdAt: DateTime.now(),
        isSynced: false,
      );

      final cached = await _getCachedEntries();
      await _saveCachedEntries([offlineEntry, ...cached]);

      // Add to sync queue
      await _addToPendingSync({
        'type': 'create',
        'data': fields,
        'temp_id': tempId,
      });

      return offlineEntry;
    }
  }

  Future<JournalEntryModel> updateEntry({
    required int id,
    String? title,
    String? content,
    String? mood,
    bool? isPrivate,
    bool? isDraft,
    String? sharingType,
    List<int>? sharedWithIds,
    DateTime? entryDate,
    dynamic imageFile,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (content != null) body['content'] = content;
    if (mood != null) body['mood'] = mood;
    if (sharingType != null) {
      body['sharing_type'] = sharingType;
      body['is_private'] = sharingType == 'private' ? 1 : 0;
    }
    if (sharedWithIds != null) body['shared_with_ids'] = sharedWithIds;
    if (isDraft != null) body['is_draft'] = isDraft ? 1 : 0;
    if (entryDate != null) body['entry_date'] = entryDate.toIso8601String();

    try {
      dynamic response;
      if (imageFile != null) {
        final fields = body.map((k, v) => MapEntry(k, v is List ? jsonEncode(v) : v.toString()));
        http.MultipartFile multipartFile;
        if (kIsWeb) {
          final bytes = await imageFile.readAsBytes();
          final rawName = (imageFile.name is String && (imageFile.name as String).isNotEmpty)
              ? imageFile.name as String
              : 'thought_${DateTime.now().millisecondsSinceEpoch}.jpg';
          final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
          final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
          multipartFile = http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: rawName,
            contentType: MediaType('image', subType),
          );
        } else {
          final path = imageFile is File ? imageFile.path : imageFile.path;
          final ext = path.contains('.') ? path.split('.').last.toLowerCase() : 'jpg';
          final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
          multipartFile = await http.MultipartFile.fromPath(
            'image',
            path,
            contentType: MediaType('image', subType),
          );
        }
        response = await _client.uploadFilesPut('journal/$id', fields: fields, files: [multipartFile]);
      } else {
        response = await _client.put('journal/$id', body: body);
      }
      return JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
    } catch (e) {
      await _addToPendingSync({
        'type': 'update',
        'id': id,
        'data': body,
      });
      rethrow;
    }
  }

  Future<void> shareEntry({
    required int id,
    required String sharingType,
    List<int>? sharedWithIds,
  }) async {
    await _client.post('journal/$id/share', body: {
      'sharing_type': sharingType,
      if (sharedWithIds != null) 'shared_with_ids': sharedWithIds,
    });
  }

  Future<void> deleteEntry(int id) async {
    try {
      await _client.delete('journal/$id');
    } catch (e) {
      await _addToPendingSync({
        'type': 'delete',
        'id': id,
      });
      rethrow;
    }
  }

  Future<Map<String, dynamic>> toggleReaction(int entryId, String reactionType) async {
    final response = await _client.post('journal/$entryId/reactions', body: {
      'reaction_type': reactionType,
    });
    return response as Map<String, dynamic>;
  }
}

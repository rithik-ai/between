import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/journal_entry_model.dart';

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return JournalRepository(client);
});

class JournalRepository {
  final ApiClient _client;

  JournalRepository(this._client);

  Future<List<JournalEntryModel>> getEntries({
    String? search,
    String? mood,
    bool? isDraft,
    DateTime? date,
  }) async {
    final query = <String, dynamic>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (mood != null && mood.isNotEmpty) 'mood': mood,
      if (isDraft != null) 'is_draft': isDraft ? '1' : '0',
      if (date != null) 'date': date.toIso8601String().substring(0, 10),
    };

    final response = await _client.get('journal', query: query);
    final list = response['entries'] as List? ?? [];
    return list.map((json) => JournalEntryModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<JournalEntryModel> getEntryById(int id) async {
    final response = await _client.get('journal/$id');
    return JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
  }

  Future<JournalEntryModel> createEntry({
    required String title,
    required String content,
    required String mood,
    bool isDraft = false,
    bool isPrivate = true,
    required DateTime entryDate,
  }) async {
    final response = await _client.post('journal', body: {
      'title': title,
      'content': content,
      'mood': mood,
      'is_draft': isDraft,
      'is_private': isPrivate,
      'entry_date': entryDate.toIso8601String(),
    });
    return JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
  }

  Future<JournalEntryModel> updateEntry(
    int id, {
    String? title,
    String? content,
    String? mood,
    bool? isDraft,
    bool? isPrivate,
    DateTime? entryDate,
  }) async {
    final body = <String, dynamic>{
      if (title != null) 'title': title,
      if (content != null) 'content': content,
      if (mood != null) 'mood': mood,
      if (isDraft != null) 'is_draft': isDraft,
      if (isPrivate != null) 'is_private': isPrivate,
      if (entryDate != null) 'entry_date': entryDate.toIso8601String(),
    };

    final response = await _client.put('journal/$id', body: body);
    return JournalEntryModel.fromJson(response['entry'] as Map<String, dynamic>);
  }

  Future<void> deleteEntry(int id) async {
    await _client.delete('journal/$id');
  }
}

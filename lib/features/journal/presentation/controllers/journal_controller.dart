import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../../data/journal_repository.dart';

class JournalFilter {
  final String? search;
  final String? mood;
  final bool? isDraft;
  final DateTime? date;

  const JournalFilter({
    this.search,
    this.mood,
    this.isDraft,
    this.date,
  });

  JournalFilter copyWith({
    String? search,
    String? mood,
    bool? isDraft,
    DateTime? date,
    bool clearDate = false,
  }) {
    return JournalFilter(
      search: search ?? this.search,
      mood: mood ?? this.mood,
      isDraft: isDraft ?? this.isDraft,
      date: clearDate ? null : (date ?? this.date),
    );
  }
}

final journalFilterProvider = StateProvider<JournalFilter>((ref) => const JournalFilter());

final journalListProvider = FutureProvider.autoDispose<List<JournalEntryModel>>((ref) async {
  final repo = ref.watch(journalRepositoryProvider);
  final filter = ref.watch(journalFilterProvider);
  return repo.getEntries(
    search: filter.search,
    mood: filter.mood,
    isDraft: filter.isDraft,
    date: filter.date,
  );
});

final journalDetailProvider = FutureProvider.family.autoDispose<JournalEntryModel, int>((ref, id) async {
  final repo = ref.watch(journalRepositoryProvider);
  return repo.getEntryById(id);
});

class JournalNotifier extends StateNotifier<AsyncValue<void>> {
  final JournalRepository _repo;
  final Ref _ref;

  JournalNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<JournalEntryModel> createEntry({
    required String title,
    required String content,
    required String mood,
    bool isDraft = false,
    bool isPrivate = true,
    required DateTime entryDate,
  }) async {
    state = const AsyncValue.loading();
    try {
      final entry = await _repo.createEntry(
        title: title,
        content: content,
        mood: mood,
        isDraft: isDraft,
        isPrivate: isPrivate,
        entryDate: entryDate,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
      return entry;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateEntry(
    int id, {
    String? title,
    String? content,
    String? mood,
    bool? isDraft,
    bool? isPrivate,
    DateTime? entryDate,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repo.updateEntry(
        id,
        title: title,
        content: content,
        mood: mood,
        isDraft: isDraft,
        isPrivate: isPrivate,
        entryDate: entryDate,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
      _ref.invalidate(journalDetailProvider(id));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteEntry(int id) async {
    state = const AsyncValue.loading();
    try {
      await _repo.deleteEntry(id);
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final journalNotifierProvider = StateNotifierProvider<JournalNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(journalRepositoryProvider);
  return JournalNotifier(repo, ref);
});

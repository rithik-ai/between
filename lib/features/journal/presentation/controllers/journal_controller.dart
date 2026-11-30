import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:between_us/shared/models/journal_entry_model.dart';
import 'package:between_us/features/journal/data/journal_repository.dart';

class JournalFilter {
  final String? search;
  final String? mood;
  final bool? isDraft;
  final DateTime? date;

  const JournalFilter({this.search, this.mood, this.isDraft, this.date});

  JournalFilter copyWith({
    String? search,
    String? mood,
    bool? isDraft,
    DateTime? date,
    bool clearMood = false,
    bool clearDate = false,
  }) {
    return JournalFilter(
      search: search ?? this.search,
      mood: clearMood ? null : (mood ?? this.mood),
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

final sharedWithMeThoughtsProvider = FutureProvider.autoDispose<List<JournalEntryModel>>((ref) async {
  final repo = ref.watch(journalRepositoryProvider);
  return repo.getSharedWithMe();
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
    String? mood,
    bool isPrivate = true,
    bool isDraft = false,
    String sharingType = 'private',
    List<int>? sharedWithIds,
    DateTime? entryDate,
    dynamic imageFile,
  }) async {
    state = const AsyncValue.loading();
    try {
      final entry = await _repo.createEntry(
        title: title,
        content: content,
        mood: mood,
        isPrivate: isPrivate,
        isDraft: isDraft,
        sharingType: sharingType,
        sharedWithIds: sharedWithIds,
        entryDate: entryDate,
        imageFile: imageFile,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
      _ref.invalidate(sharedWithMeThoughtsProvider);
      return entry;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateEntry({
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
    state = const AsyncValue.loading();
    try {
      await _repo.updateEntry(
        id: id,
        title: title,
        content: content,
        mood: mood,
        isPrivate: isPrivate,
        isDraft: isDraft,
        sharingType: sharingType,
        sharedWithIds: sharedWithIds,
        entryDate: entryDate,
        imageFile: imageFile,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
      _ref.invalidate(sharedWithMeThoughtsProvider);
      _ref.invalidate(journalDetailProvider(id));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> shareEntry({
    required int id,
    required String sharingType,
    List<int>? sharedWithIds,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repo.shareEntry(
        id: id,
        sharingType: sharingType,
        sharedWithIds: sharedWithIds,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(journalListProvider);
      _ref.invalidate(sharedWithMeThoughtsProvider);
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
      _ref.invalidate(sharedWithMeThoughtsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> toggleReaction(int entryId, String reactionType) async {
    try {
      await _repo.toggleReaction(entryId, reactionType);
      _ref.invalidate(sharedWithMeThoughtsProvider);
      _ref.invalidate(journalDetailProvider(entryId));
    } catch (_) {}
  }
}

final journalNotifierProvider = StateNotifierProvider<JournalNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(journalRepositoryProvider);
  return JournalNotifier(repo, ref);
});

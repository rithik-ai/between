import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../shared/models/memory_model.dart';
import '../../data/memories_repository.dart';

class MemoriesFilter {
  final String? search;
  final String? tag;
  final String? visibility;
  final String sort;

  const MemoriesFilter({
    this.search,
    this.tag,
    this.visibility,
    this.sort = 'desc',
  });

  MemoriesFilter copyWith({
    String? search,
    String? tag,
    String? visibility,
    String? sort,
  }) {
    return MemoriesFilter(
      search: search ?? this.search,
      tag: tag ?? this.tag,
      visibility: visibility ?? this.visibility,
      sort: sort ?? this.sort,
    );
  }
}

final memoriesFilterProvider = StateProvider<MemoriesFilter>((ref) => const MemoriesFilter());

final memoriesListProvider = FutureProvider.autoDispose<List<MemoryModel>>((ref) async {
  final repo = ref.watch(memoriesRepositoryProvider);
  final filter = ref.watch(memoriesFilterProvider);
  return repo.getMemories(
    search: filter.search,
    tag: filter.tag,
    visibility: filter.visibility,
    sort: filter.sort,
  );
});

final memoryDetailProvider = FutureProvider.family.autoDispose<MemoryModel, int>((ref, id) async {
  final repo = ref.watch(memoriesRepositoryProvider);
  return repo.getMemoryById(id);
});

class MemoriesNotifier extends StateNotifier<AsyncValue<void>> {
  final MemoriesRepository _repo;
  final Ref _ref;

  MemoriesNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<MemoryModel> createMemory({
    required String title,
    required String description,
    required DateTime memoryDate,
    String? location,
    String visibility = 'private',
    List<String> tags = const [],
    List<XFile> mediaFiles = const [],
  }) async {
    state = const AsyncValue.loading();
    try {
      final memory = await _repo.createMemory(
        title: title,
        description: description,
        memoryDate: memoryDate,
        location: location,
        visibility: visibility,
        tags: tags,
        mediaFiles: mediaFiles,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(memoriesListProvider);
      return memory;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateMemory(
    int id, {
    String? title,
    String? description,
    DateTime? memoryDate,
    String? location,
    String? visibility,
    List<String>? tags,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repo.updateMemory(
        id,
        title: title,
        description: description,
        memoryDate: memoryDate,
        location: location,
        visibility: visibility,
        tags: tags,
      );
      state = const AsyncValue.data(null);
      _ref.invalidate(memoriesListProvider);
      _ref.invalidate(memoryDetailProvider(id));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> deleteMemory(int id) async {
    state = const AsyncValue.loading();
    try {
      await _repo.deleteMemory(id);
      state = const AsyncValue.data(null);
      _ref.invalidate(memoriesListProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final memoriesNotifierProvider = StateNotifierProvider<MemoriesNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(memoriesRepositoryProvider);
  return MemoriesNotifier(repo, ref);
});

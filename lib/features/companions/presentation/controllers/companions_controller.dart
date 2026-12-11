import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_provider.dart';
import '../../../../shared/models/companion_model.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../../shared/models/user_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../../data/companions_repository.dart';

final companionsListProvider = FutureProvider.autoDispose<List<CompanionModel>>((ref) async {
  final repo = ref.watch(companionsRepositoryProvider);
  return repo.getCompanions();
});

final companionRequestsProvider = FutureProvider.autoDispose<List<CompanionRequestModel>>((ref) async {
  final repo = ref.watch(companionsRepositoryProvider);
  return repo.getRequests();
});

final incomingRequestsCountProvider = Provider.autoDispose<int>((ref) {
  final requests = ref.watch(companionRequestsProvider).value ?? [];
  final currentUserId = ref.watch(authStateProvider).value?.id ?? 0;
  return requests.where((r) => r.receiverId == currentUserId && r.status == 'pending').length;
});

final companionSharedMemoriesProvider =
    FutureProvider.family.autoDispose<List<MemoryModel>, int>((ref, companionId) async {
  final repo = ref.watch(companionsRepositoryProvider);
  return repo.getSharedMemoriesWithCompanion(companionId);
});

final userProfileProvider =
    FutureProvider.family.autoDispose<UserModel, int>((ref, userId) async {
  final client = ref.watch(apiClientProvider);
  final response = await client.get('users/$userId');
  return UserModel.fromJson(response['user'] as Map<String, dynamic>);
});

final userCircleProvider = FutureProvider.family
    .autoDispose<List<({UserModel user, String relationshipStatus})>, int>((ref, userId) async {
  final repo = ref.watch(companionsRepositoryProvider);
  return repo.getUserCircle(userId);
});

class CompanionsNotifier extends StateNotifier<AsyncValue<void>> {
  final CompanionsRepository _repo;
  final Ref _ref;

  CompanionsNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<void> sendRequest(String username) async {
    state = const AsyncValue.loading();
    try {
      await _repo.sendRequest(username);
      state = const AsyncValue.data(null);
      _ref.invalidate(companionRequestsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> acceptRequest(int requestId) async {
    try {
      await _repo.acceptRequest(requestId);
      _ref.invalidate(companionRequestsProvider);
      _ref.invalidate(companionsListProvider);
      _ref.invalidate(notificationsListProvider);
      _ref.invalidate(unreadNotificationsCountProvider);
      _ref.invalidate(sharedWithMeThoughtsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> rejectRequest(int requestId) async {
    try {
      await _repo.rejectRequest(requestId);
      _ref.invalidate(companionRequestsProvider);
      _ref.invalidate(notificationsListProvider);
      _ref.invalidate(unreadNotificationsCountProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> cancelRequest(int requestId) async {
    try {
      await _repo.cancelRequest(requestId);
      _ref.invalidate(companionRequestsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> removeCompanion(int companionId) async {
    try {
      await _repo.removeCompanion(companionId);
      _ref.invalidate(companionsListProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<List<UserModel>> searchUsers(String query) async {
    return _repo.searchUsers(query);
  }
}

final companionsNotifierProvider =
    StateNotifierProvider<CompanionsNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(companionsRepositoryProvider);
  return CompanionsNotifier(repo, ref);
});

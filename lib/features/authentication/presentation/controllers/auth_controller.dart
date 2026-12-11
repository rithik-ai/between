import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/auth_repository.dart';

final authStateProvider = StateNotifierProvider<AuthController, AsyncValue<UserModel?>>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AuthController(repo);
});

class AuthController extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthRepository _repo;

  AuthController(this._repo) : super(const AsyncValue.loading()) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    try {
      // 1. Fast local session restore (no network blocking on startup!)
      final token = await _repo.getToken();
      if (token == null || token.isEmpty) {
        state = const AsyncValue.data(null);
        return;
      }

      final cachedUser = await _repo.getLocalUser();
      if (cachedUser != null) {
        // Immediately show Home with cached user — zero Welcome/Login flicker
        state = AsyncValue.data(cachedUser);
        // 2. Verify session validity in background without blocking startup UI
        _verifySessionInBackground();
        return;
      }

      // Token exists but no cached profile yet — fetch from backend
      final user = await _repo.verifyCurrentUser();
      state = AsyncValue.data(user);
    } catch (_) {
      state = const AsyncValue.data(null);
    }
  }

  Future<void> _verifySessionInBackground() async {
    try {
      final verifiedUser = await _repo.verifyCurrentUser();
      if (!mounted) return;
      state = AsyncValue.data(verifiedUser);
    } catch (_) {
      // Keep cached user on transient network errors
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.login(email: email, password: password);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> register({
    required String displayName,
    required String username,
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.register(
        displayName: displayName,
        username: username,
        email: email,
        password: password,
      );
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> updateProfile({
    String? displayName,
    String? bio,
    String? avatarPath,
    Uint8List? avatarBytes,
    String? avatarFileName,
  }) async {
    try {
      final updated = await _repo.updateProfile(
        displayName: displayName,
        bio: bio,
        avatarPath: avatarPath,
        avatarBytes: avatarBytes,
        avatarFileName: avatarFileName,
      );
      state = AsyncValue.data(updated);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> forgotPassword(String email) async {
    await _repo.forgotPassword(email);
  }

  Future<void> resetPassword({
    required String email,
    required String newPassword,
    String? token,
  }) async {
    await _repo.resetPassword(email: email, newPassword: newPassword, token: token);
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncValue.data(null);
  }

  Future<void> deleteAccount() async {
    await _repo.deleteAccount();
    state = const AsyncValue.data(null);
  }
}

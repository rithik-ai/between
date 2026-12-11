import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_provider.dart';
import '../../../shared/models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRepository(client);
});

class AuthRepository {
  final ApiClient _client;

  AuthRepository(this._client);

  Future<UserModel> register({
    required String displayName,
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _client.post('auth/register', body: {
      'display_name': displayName,
      'username': username,
      'email': email,
      'password': password,
    });

    final token = response['token'] as String;
    await _client.setToken(token);

    final user = UserModel.fromJson(response['user']);
    await _saveLocalUser(user);
    return user;
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post('auth/login', body: {
      'email': email,
      'password': password,
    });

    final token = response['token'] as String;
    await _client.setToken(token);

    final user = UserModel.fromJson(response['user']);
    await _saveLocalUser(user);
    return user;
  }

  Future<String?> getToken() => _client.getToken();

  Future<UserModel?> verifyCurrentUser() async {
    final token = await _client.getToken();
    if (token == null || token.isEmpty) {
      await _clearLocalUser();
      return null;
    }

    try {
      final response = await _client.get('auth/me');
      final user = UserModel.fromJson(response['user']);
      await _saveLocalUser(user);
      return user;
    } catch (e) {
      // Only clear session if backend explicitly rejects the token (401 Unauthorized)
      final msg = e.toString();
      if (msg.contains('401') ||
          msg.contains('Authentication required') ||
          msg.contains('Unauthorized') ||
          msg.contains('Invalid or expired token')) {
        await _client.setToken(null);
        await _clearLocalUser();
        return null;
      }
      // On network outage / server cold start, keep cached session alive
      return getLocalUser();
    }
  }

  Future<UserModel?> getCurrentUser() => verifyCurrentUser();

  Future<void> _clearLocalUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.userKey);
    } catch (_) {}
  }

  Future<UserModel> updateProfile({
    String? displayName,
    String? bio,
    String? avatarPath,
    Uint8List? avatarBytes,
    String? avatarFileName,
  }) async {
    if (avatarBytes != null || avatarPath != null) {
      http.MultipartFile file;
      if (avatarBytes != null) {
        final rawName = (avatarFileName != null && avatarFileName.isNotEmpty)
            ? avatarFileName
            : 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ext = rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
        final subType = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
        file = http.MultipartFile.fromBytes(
          'avatar',
          avatarBytes,
          filename: rawName,
          contentType: MediaType('image', subType),
        );
      } else {
        file = await http.MultipartFile.fromPath('avatar', avatarPath!);
      }
      final response = await _client.uploadFilesPut(
        'users/me',
        fields: {
          if (displayName != null) 'display_name': displayName,
          if (bio != null) 'bio': bio,
        },
        files: [file],
      );
      final updated = UserModel.fromJson(response['user']);
      await _saveLocalUser(updated);
      return updated;
    } else {
      final response = await _client.put('users/me', body: {
        if (displayName != null) 'display_name': displayName,
        if (bio != null) 'bio': bio,
      });
      final updated = UserModel.fromJson(response['user']);
      await _saveLocalUser(updated);
      return updated;
    }
  }

  Future<void> forgotPassword(String email) async {
    await _client.post('auth/forgot-password', body: {'email': email});
  }

  Future<void> resetPassword({
    required String email,
    required String newPassword,
    String? token,
  }) async {
    await _client.post('auth/reset-password', body: {
      'email': email,
      'new_password': newPassword,
      if (token != null) 'token': token,
    });
  }

  Future<void> logout() async {
    try {
      await _client.post('auth/logout');
    } catch (_) {}
    await _client.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.userKey);
  }

  Future<void> deleteAccount() async {
    await _client.delete('users/me');
    await logout();
  }

  Future<void> _saveLocalUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));
  }

  Future<UserModel?> getLocalUser() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(AppConstants.userKey);
    if (str == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(str));
    } catch (_) {
      return null;
    }
  }
}

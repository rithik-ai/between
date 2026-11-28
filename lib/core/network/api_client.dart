import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../constants/app_constants.dart';
import '../errors/app_exception.dart';

class ApiClient {
  final http.Client _client;
  String? _cachedToken;
  static const Duration _timeout = Duration(seconds: 50);

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// Non-blocking ping to wake up free cloud tier servers (Render)
  void warmup() {
    try {
      _client.get(_uri('health')).then((_) {}).catchError((_) {});
    } catch (_) {}
  }

  Future<void> setToken(String? token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(AppConstants.tokenKey);
    } else {
      await prefs.setString(AppConstants.tokenKey, token);
    }
  }

  Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(AppConstants.tokenKey);
    return _cachedToken;
  }

  Future<Map<String, String>> _headers({Map<String, String>? extra}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (extra != null) {
      headers.addAll(extra);
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final urlStr = '${AppConfig.apiBaseUrl}/$cleanPath';
    final baseUri = Uri.parse(urlStr);
    if (queryParameters == null || queryParameters.isEmpty) {
      return baseUri;
    }
    final convertedQuery = queryParameters.map(
      (key, value) => MapEntry(key, value.toString()),
    );
    return baseUri.replace(queryParameters: convertedQuery);
  }

  dynamic _processResponse(http.Response response) {
    dynamic body;
    try {
      if (response.body.isNotEmpty) {
        body = jsonDecode(response.body);
      }
    } catch (_) {
      body = {'error': response.body};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = (body is Map && body['message'] != null)
        ? body['message'].toString()
        : (body is Map && body['error'] != null)
            ? body['error'].toString()
            : 'Request failed with status ${response.statusCode}';

    if (response.statusCode == 401) {
      throw AuthException(message, statusCode: response.statusCode);
    } else if (response.statusCode == 404) {
      throw NotFoundException(message);
    } else if (response.statusCode == 400 || response.statusCode == 422) {
      throw ValidationException(message, statusCode: response.statusCode, details: body);
    } else {
      throw AppException(message, statusCode: response.statusCode, details: body);
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final headers = await _headers();
      final response = await _client
          .get(_uri(path, query), headers: headers)
          .timeout(_timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Sanctuary server is waking up. Please tap again in a few seconds.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error connecting to sanctuary. Please try again.');
    }
  }

  Future<dynamic> post(String path, {dynamic body}) async {
    try {
      final headers = await _headers();
      final response = await _client
          .post(
            _uri(path),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Sanctuary server is waking up. Please tap again in a few seconds.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error connecting to sanctuary. Please try again.');
    }
  }

  Future<dynamic> put(String path, {dynamic body}) async {
    try {
      final headers = await _headers();
      final response = await _client
          .put(
            _uri(path),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Sanctuary server is waking up. Please tap again in a few seconds.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error connecting to sanctuary. Please try again.');
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final headers = await _headers();
      final response = await _client
          .delete(_uri(path), headers: headers)
          .timeout(_timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Sanctuary server is waking up. Please tap again in a few seconds.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error connecting to sanctuary. Please try again.');
    }
  }

  /// Multipart file upload for photos/media
  Future<dynamic> uploadFiles(
    String path, {
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(path));
      final token = await getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (fields != null) {
        request.fields.addAll(fields);
      }
      if (files != null) {
        request.files.addAll(files);
      }

      final streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamedResponse);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Photo upload timed out while connecting to sanctuary. Please retry.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error uploading file. Please try again.');
    }
  }

  /// Multipart file upload using PUT (e.g. profile update with avatar)
  Future<dynamic> uploadFilesPut(
    String path, {
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
  }) async {
    try {
      final request = http.MultipartRequest('PUT', _uri(path));
      final token = await getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (fields != null) request.fields.addAll(fields);
      if (files != null) request.files.addAll(files);
      final streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamedResponse);
      return _processResponse(response);
    } on TimeoutException {
      throw const NetworkException('Profile upload timed out. Please retry.');
    } on SocketException {
      throw const NetworkException('Unable to reach cloud sanctuary. Please check your internet connection.');
    } on http.ClientException {
      throw const NetworkException('Network error uploading profile. Please try again.');
    }
  }
}

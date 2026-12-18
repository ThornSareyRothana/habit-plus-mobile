import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiError implements Exception {
  const ApiError(this.message, {this.expired = false});
  final String message;
  final bool expired;
  @override
  String toString() => message;
}

class HabitApi {
  HabitApi({String? baseUrl, this.sessionKey = "habit.session"}) {
    const configured = String.fromEnvironment('API_URL');
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    final url =
        baseUrl ??
        (configured.isEmpty ? 'http://$host:8000/api/v1' : configured);
    if (!kDebugMode && Uri.parse(url).scheme != 'https') {
      throw StateError('Set an HTTPS API_URL for release builds.');
    }
    _client = Dio(
      BaseOptions(
        baseUrl: url,
        headers: {'Accept': 'application/json'},
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 12),
        followRedirects: false,
      ),
    );
  }

  late final Dio _client;
  static const _storage = FlutterSecureStorage();
  final String sessionKey;
  String get _key =>
      '$sessionKey.${Uri.encodeComponent(_client.options.baseUrl)}';
  String? _token;

  Future<bool> restore() async {
    try {
      _token = await _storage.read(key: _key);
      return _token != null;
    } on PlatformException {
      throw const ApiError('Could not read your saved sign-in.');
    }
  }

  Future<void> forget() async {
    _token = null;
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      throw const ApiError('Could not remove the saved sign-in.');
    }
  }

  Future<void> authenticate(
    String email,
    String password, {
    required bool register,
  }) async {
    final response = await request('POST', register ? '/register' : '/login', {
      'email': email.trim(),
      'password': password,
      if (register) 'password_confirmation': password,
    }, true);
    _token = response['token'] as String;
    try {
      await _storage.write(key: _key, value: _token);
    } on PlatformException {
      try {
        await request('POST', '/logout');
      } finally {
        _token = null;
      }
      throw const ApiError('Could not securely save your sign-in.');
    }
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
    bool anonymous = false,
  ]) async {
    try {
      final response = await _client.request<dynamic>(
        path,
        data: body,
        options: Options(
          method: method,
          headers: {
            if (!anonymous && _token != null) 'Authorization': 'Bearer $_token',
          },
        ),
      );
      if (response.statusCode == 204) return {};
      if (response.data is! Map<String, dynamic>) {
        throw const ApiError('Unexpected server response.');
      }
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      if (status == 401) {
        await forget();
        throw const ApiError('Please sign in again.', expired: true);
      }
      if (status == 422 && data is Map && data['message'] is String) {
        throw ApiError(data['message'] as String);
      }
      if (status == 429) {
        throw const ApiError('Too many requests. Try again in a minute.');
      }
      throw ApiError(
        status == null
            ? 'Cannot reach Habit+. Check your connection and the API server.'
            : 'Request failed ($status). Please try again.',
      );
    }
  }
}

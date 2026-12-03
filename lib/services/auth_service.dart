import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/login_response.dart';
import '../models/token_pair.dart';
import '../models/user_profile.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  static const kAccessToken = 'access_token';
  static const kRefreshToken = 'refresh_token';
  static const _jsonHeaders = {'Content-Type': 'application/json'};

  final http.Client _client;
  final FlutterSecureStorage _storage;

  Uri _uri(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Future<LoginResponse> login(String username, String password) async {
    final res = await _client.post(
      _uri('/auth/login'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'username': username,
        'password': password,
        'expiresInMins': AppConfig.accessTokenMinutes,
      }),
    );

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw AuthException(
        data['message']?.toString() ?? 'Error al iniciar sesion',
      );
    }

    final loginRes = LoginResponse.fromJson(data);
    await _storage.write(key: kAccessToken, value: loginRes.accessToken);
    await _storage.write(key: kRefreshToken, value: loginRes.refreshToken);
    return loginRes;
  }

  Future<bool> hasSession() async {
    final refresh = await _storage.read(key: kRefreshToken);
    return refresh != null && refresh.isNotEmpty;
  }

  Future<UserProfile> getProfile({bool retryAfterRefresh = true}) async {
    final accessToken = await _storage.read(key: kAccessToken);
    final res = await _client.get(
      _uri('/auth/me'),
      headers: {
        ..._jsonHeaders,
        if (accessToken != null) 'Authorization': 'Bearer $accessToken',
      },
    );

    if (res.statusCode == 200) {
      return UserProfile.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    }

    if ((res.statusCode == 401 || res.statusCode == 403) && retryAfterRefresh) {
      final refreshed = await refreshSession();
      if (refreshed) {
        return getProfile(retryAfterRefresh: false);
      }
      await logout();
      throw const AuthException('Sesion expirada. Inicia sesion nuevamente.');
    }

    throw AuthException('No se pudo obtener el perfil (codigo ${res.statusCode})');
  }

  Future<bool> refreshSession() async {
    final refreshToken = await _storage.read(key: kRefreshToken);
    if (refreshToken == null || refreshToken.isEmpty) return false;

    final res = await _client.post(
      _uri('/auth/refresh'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'refreshToken': refreshToken,
        'expiresInMins': AppConfig.accessTokenMinutes,
      }),
    );

    if (res.statusCode != 200) return false;

    final pair = TokenPair.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    await _storage.write(key: kAccessToken, value: pair.accessToken);
    await _storage.write(key: kRefreshToken, value: pair.refreshToken);
    return true;
  }

  Future<void> logout() async {
    await _storage.delete(key: kAccessToken);
    await _storage.delete(key: kRefreshToken);
  }
}
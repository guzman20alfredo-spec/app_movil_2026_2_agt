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

  static const _kAccessToken = 'access_token';
  static const _kRefreshToken = 'refresh_token';
  static const _jsonHeaders = {'Content-Type': 'application/json'};

  final http.Client _client;
  final FlutterSecureStorage _storage;

  Uri _uri(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  Future<LoginResponse> login(String username, String password) async {
    final response = await _client.post(
      _uri('/auth/login'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'username': username.trim(),
        'password': password,
        'expiresInMins': AppConfig.accessTokenMinutes,
      }),
    );

    final decoded = _decodeJsonMap(response.body);
    if (response.statusCode != 200) {
      final msg = decoded['message']?.toString() ?? 'Credenciales invalidas';
      throw AuthException(msg);
    }

    final loginData = LoginResponse.fromJson(decoded);
    await _storage.write(key: _kAccessToken, value: loginData.accessToken);
    await _storage.write(key: _kRefreshToken, value: loginData.refreshToken);
    return loginData;
  }

  Future<bool> hasSession() async {
    final refreshToken = await _storage.read(key: _kRefreshToken);
    return refreshToken != null && refreshToken.isNotEmpty;
  }

  Future<UserProfile> getProfile({bool allowRetry = true}) async {
    final accessToken = await _storage.read(key: _kAccessToken);
    if (accessToken == null || accessToken.isEmpty) {
      final refreshed = allowRetry ? await refreshSession() : false;
      if (!refreshed) {
        await logout();
        throw const AuthException('Sesion expirada. Inicia sesion nuevamente.');
      }
      return getProfile(allowRetry: false);
    }

    final response = await _client.get(
      _uri('/auth/me'),
      headers: {
        ..._jsonHeaders,
        'Authorization': 'Bearer $accessToken',
      },
    );

    if ((response.statusCode == 401 || response.statusCode == 403) &&
        allowRetry) {
      final refreshed = await refreshSession();
      if (refreshed) {
        return getProfile(allowRetry: false);
      }
      await logout();
      throw const AuthException('Sesion expirada. Inicia sesion nuevamente.');
    }

    final decoded = _decodeJsonMap(response.body);
    if (response.statusCode != 200) {
      final msg =
          decoded['message']?.toString() ?? 'No se pudo obtener el perfil.';
      throw AuthException(msg);
    }

    return UserProfile.fromJson(decoded);
  }

  Future<bool> refreshSession() async {
    final refreshToken = await _storage.read(key: _kRefreshToken);
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await _client.post(
        _uri('/auth/refresh'),
        headers: _jsonHeaders,
        body: jsonEncode({
          'refreshToken': refreshToken,
          'expiresInMins': AppConfig.accessTokenMinutes,
        }),
      );

      if (response.statusCode != 200) {
        return false;
      }

      final decoded = _decodeJsonMap(response.body);
      final pair = TokenPair.fromJson(decoded);
      await _storage.write(key: _kAccessToken, value: pair.accessToken);
      await _storage.write(key: _kRefreshToken, value: pair.refreshToken);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: _kAccessToken);
    await _storage.delete(key: _kRefreshToken);
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    final parsed = jsonDecode(body);
    if (parsed is Map<String, dynamic>) return parsed;
    return <String, dynamic>{};
  }
}
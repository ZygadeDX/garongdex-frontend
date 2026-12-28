import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/user_model.dart';

/// Exception khusus untuk kesalahan autentikasi yang siap ditampilkan di UI.
class AuthException implements Exception {
  final String message;
  final int? statusCode;

  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Service untuk mengelola proses login, sesi pengguna, dan penyimpanan JWT aman.
class AuthService {
  static const String baseUrl = 'https://garongdex-api.onrender.com';
  static const String _tokenKey = 'garongdex_jwt_token';
  static const String _userKey = 'garongdex_user_profile';
  static const Duration _timeout = Duration(seconds: 25);

  final FlutterSecureStorage _secureStorage;
  final http.Client _httpClient;

  AuthService({
    FlutterSecureStorage? secureStorage,
    http.Client? httpClient,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _httpClient = httpClient ?? http.Client();

  /// Melakukan login ke backend POST /api/auth/login dan menyimpan JWT secara aman.
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/api/auth/login');

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'username': username.trim(),
              'password': password,
            }),
          )
          .timeout(_timeout);

      final Map<String, dynamic> decoded = _tryDecodeJson(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final loginResponse = LoginResponse.fromJson(decoded);
        if (loginResponse.token.isEmpty) {
          throw const AuthException(
            'Respons server tidak menyertakan token autentikasi.',
          );
        }

        await _secureStorage.write(
          key: _tokenKey,
          value: loginResponse.token,
        );
        await _secureStorage.write(
          key: _userKey,
          value: jsonEncode(loginResponse.user.toJson()),
        );

        return loginResponse;
      }

      final serverMessage = (decoded['message'] ?? '').toString().trim();
      final fallbackMessage = response.statusCode == 401
          ? 'Username atau password salah.'
          : 'Login gagal (kode ${response.statusCode}).';

      throw AuthException(
        serverMessage.isNotEmpty ? serverMessage : fallbackMessage,
        statusCode: response.statusCode,
      );
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
        'Koneksi ke server habis waktu. Server mungkin sedang bangun, coba lagi.',
      );
    } on SocketException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } on http.ClientException {
      throw const AuthException(
        'Gagal menghubungi server GarongDex. Coba beberapa saat lagi.',
      );
    } catch (_) {
      throw const AuthException(
        'Terjadi kesalahan tak terduga saat memproses login.',
      );
    }
  }

  /// Mengambil token JWT dari secure storage tanpa mengeksposnya ke log.
  Future<String?> getToken() async {
    return _secureStorage.read(key: _tokenKey);
  }

  /// Mengambil profil pengguna yang tersimpan di secure storage.
  Future<User?> getSavedUser() async {
    final rawUser = await _secureStorage.read(key: _userKey);
    if (rawUser == null || rawUser.isEmpty) {
      return null;
    }
    try {
      final map = jsonDecode(rawUser) as Map<String, dynamic>;
      return User.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Mengecek apakah sesi token dan user masih tersimpan.
  Future<bool> hasActiveSession() async {
    final token = await getToken();
    final user = await getSavedUser();
    return token != null && token.isNotEmpty && user != null;
  }

  /// Menghapus token dan data pengguna saat logout.
  Future<void> logout() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _userKey);
  }

  Map<String, dynamic> _tryDecodeJson(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}

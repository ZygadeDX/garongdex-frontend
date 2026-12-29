import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user_model.dart';
import 'dio_client.dart';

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
  static const String baseUrl = DioClient.baseUrl;
  static const String _tokenKey = 'garongdex_jwt_token';
  static const String _userKey = 'garongdex_user_profile';

  final FlutterSecureStorage _secureStorage;
  final DioClient _dioClient;

  AuthService({
    FlutterSecureStorage? secureStorage,
    DioClient? dioClient,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _dioClient = dioClient ?? DioClient();

  /// Melakukan login ke backend POST /api/auth/login dan menyimpan JWT secara aman.
  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        '/api/auth/login',
        data: {
          'username': username.trim(),
          'password': password,
        },
        options: Options(extra: const {'requiresAuth': false}),
      );

      final decoded = DioClient.extractResponseMap(response.data);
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
    } on AuthException {
      rethrow;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      throw AuthException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Username atau password salah.',
          fallbackMessage: statusCode != null
              ? 'Login gagal (kode $statusCode).'
              : 'Gagal menghubungi server GarongDex. Coba beberapa saat lagi.',
        ),
        statusCode: statusCode,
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

  /// Mengecek apakah token JWT sudah melewati waktu kedaluwarsa (`exp`).
  bool isTokenExpired(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return true;
    try {
      final normalized = base64Url.normalize(parts[1]);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(payloadJson);
      if (payload is Map<String, dynamic> && payload['exp'] is num) {
        final expSeconds = (payload['exp'] as num).toInt();
        final expiry = DateTime.fromMillisecondsSinceEpoch(expSeconds * 1000);
        return DateTime.now().isAfter(expiry);
      }
      return false;
    } catch (_) {
      return true;
    }
  }

  /// Mengecek apakah sesi token dan user masih tersimpan dan belum expired.
  Future<bool> hasActiveSession() async {
    final token = await getToken();
    final user = await getSavedUser();
    if (token == null || token.isEmpty || user == null) {
      return false;
    }
    if (isTokenExpired(token)) {
      await logout();
      return false;
    }
    return true;
  }

  /// Menghapus token dan data pengguna saat logout.
  Future<void> logout() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _userKey);
  }
}


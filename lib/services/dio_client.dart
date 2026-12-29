import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// Konfigurasi Dio terpusat untuk komunikasi API GarongDex.
class DioClient {
  static const String baseUrl = 'https://garongdex-api.onrender.com';
  static const Duration connectTimeout = Duration(seconds: 25);
  static const Duration receiveTimeout = Duration(seconds: 25);

  final Dio dio;

  DioClient({
    Future<String?> Function()? tokenProvider,
    Dio? dioInstance,
  }) : dio = dioInstance ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: connectTimeout,
                receiveTimeout: receiveTimeout,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    if (tokenProvider != null) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final requiresAuth = options.extra['requiresAuth'] != false;
            final hasAuthHeader = options.headers.containsKey('Authorization');
            if (requiresAuth && !hasAuthHeader) {
              final token = await tokenProvider();
              if (token == null || token.isEmpty) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response(
                      requestOptions: options,
                      statusCode: 401,
                      data: const {
                        'message':
                            'Token autentikasi tidak ditemukan. Silakan login ulang.',
                      },
                    ),
                  ),
                );
                return;
              }
              options.headers['Authorization'] = 'Bearer $token';
            }
            handler.next(options);
          },
        ),
      );
    }
  }

  /// Mengonversi data respons Dio menjadi Map JSON secara aman.
  static Map<String, dynamic> extractResponseMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return data.map((key, value) => MapEntry(key.toString(), value));
    }
    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        if (decoded is Map) {
          return decoded.map((key, value) => MapEntry(key.toString(), value));
        }
      } catch (_) {
        return <String, dynamic>{};
      }
    }
    return <String, dynamic>{};
  }

  /// Menangani error Dio secara terpusat menjadi pesan yang ramah pengguna.
  static String extractErrorMessage(
    DioException error, {
    String? unauthorizedMessage,
    String? fallbackMessage,
  }) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'Koneksi ke server habis waktu. Server mungkin sedang bangun, coba lagi.';
      case DioExceptionType.connectionError:
        return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      case DioExceptionType.cancel:
        return 'Permintaan ke server dibatalkan.';
      case DioExceptionType.badCertificate:
        return 'Sertifikat keamanan server tidak valid.';
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode == 401 && unauthorizedMessage != null) {
          return unauthorizedMessage;
        }
        final decoded = extractResponseMap(error.response?.data);
        final serverMessage = (decoded['message'] ?? '').toString().trim();
        if (serverMessage.isNotEmpty) {
          return serverMessage;
        }
        if (statusCode == 401) {
          return 'Sesi tidak valid atau autentikasi gagal.';
        }
        if (fallbackMessage != null) {
          return fallbackMessage;
        }
        return statusCode != null
            ? 'Permintaan gagal (kode $statusCode).'
            : 'Permintaan ke server gagal.';
      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
        }
        return fallbackMessage ??
            'Gagal menghubungi server GarongDex. Coba beberapa saat lagi.';
    }
  }
}

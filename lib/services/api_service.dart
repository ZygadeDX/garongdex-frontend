import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/species_model.dart';
import 'auth_service.dart';

/// Service untuk komunikasi ke endpoint API GarongDex yang terautentikasi.
class ApiService {
  static const String baseUrl = AuthService.baseUrl;
  static const Duration _timeout = Duration(seconds: 25);

  final AuthService _authService;
  final http.Client _httpClient;

  ApiService({
    AuthService? authService,
    http.Client? httpClient,
  })  : _authService = authService ?? AuthService(),
        _httpClient = httpClient ?? http.Client();

  /// Mengecek status server melalui GET /health.
  Future<bool> checkHealth() async {
    try {
      final response = await _httpClient
          .get(Uri.parse('$baseUrl/health'))
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded['status'] == 'ok';
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Mengakses endpoint GET /api/species menggunakan JWT tersimpan
  /// untuk memverifikasi autentikasi dan koneksi backend.
  Future<SpeciesTestResult> fetchSpecies() async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      return const SpeciesTestResult(
        success: false,
        statusCode: 401,
        message: 'Token autentikasi tidak ditemukan. Silakan login ulang.',
      );
    }

    final uri = Uri.parse('$baseUrl/api/species');

    try {
      final response = await _httpClient.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      final Map<String, dynamic> decoded = _tryDecodeJson(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final rawList = decoded['data'];
        final speciesList = <Species>[];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              speciesList.add(Species.fromJson(item));
            }
          }
        }

        final message = (decoded['message'] ?? 'Koneksi API /api/species berhasil.')
            .toString();

        return SpeciesTestResult(
          success: true,
          statusCode: response.statusCode,
          message: message,
          speciesList: speciesList,
        );
      }

      final errorMessage = (decoded['message'] ??
              (response.statusCode == 401
                  ? 'Sesi tidak valid atau token ditolak server.'
                  : 'Gagal mengakses /api/species (kode ${response.statusCode}).'))
          .toString();

      return SpeciesTestResult(
        success: false,
        statusCode: response.statusCode,
        message: errorMessage,
      );
    } on TimeoutException {
      return const SpeciesTestResult(
        success: false,
        statusCode: 408,
        message: 'Permintaan ke /api/species habis waktu.',
      );
    } on SocketException {
      return const SpeciesTestResult(
        success: false,
        statusCode: 0,
        message: 'Tidak ada koneksi internet ke server.',
      );
    } catch (_) {
      return const SpeciesTestResult(
        success: false,
        statusCode: 0,
        message: 'Terjadi kesalahan saat menguji endpoint /api/species.',
      );
    }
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

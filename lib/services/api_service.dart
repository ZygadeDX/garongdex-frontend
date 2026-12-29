import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/creature_model.dart';
import '../models/species_model.dart';
import 'auth_service.dart';
import 'dio_client.dart';

/// Exception untuk operasi API non-login yang siap ditampilkan di UI.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Service untuk komunikasi ke endpoint API GarongDex yang terautentikasi.
class ApiService {
  static const String baseUrl = DioClient.baseUrl;

  final DioClient _dioClient;

  factory ApiService({
    AuthService? authService,
    DioClient? dioClient,
  }) {
    final resolvedAuthService = authService ?? AuthService();
    final resolvedDioClient =
        dioClient ?? DioClient(tokenProvider: resolvedAuthService.getToken);
    return ApiService._(resolvedDioClient);
  }

  ApiService._(this._dioClient);

  /// Mengecek status server melalui GET /health.
  Future<bool> checkHealth() async {
    try {
      final response = await _dioClient.dio.get(
        '/health',
        options: Options(extra: const {'requiresAuth': false}),
      );
      if (response.statusCode == 200) {
        final decoded = DioClient.extractResponseMap(response.data);
        return decoded['status'] == 'ok';
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Mengakses endpoint GET /api/species menggunakan JWT yang disisipkan
  /// otomatis oleh interceptor DioClient.
  Future<SpeciesTestResult> fetchSpecies() async {
    try {
      final response = await _dioClient.dio.get('/api/species');

      final decoded = DioClient.extractResponseMap(response.data);
      final rawList = decoded['data'];
      final speciesList = <Species>[];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            speciesList.add(Species.fromJson(item));
          } else if (item is Map) {
            speciesList.add(
              Species.fromJson(
                item.map((k, v) => MapEntry(k.toString(), v)),
              ),
            );
          }
        }
      }

      final message =
          (decoded['message'] ?? 'Koneksi API /api/species berhasil.')
              .toString();

      return SpeciesTestResult(
        success: true,
        statusCode: response.statusCode ?? 200,
        message: message,
        speciesList: speciesList,
      );
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode ?? 0;
      final isTimeout = e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.transformTimeout;

      return SpeciesTestResult(
        success: false,
        statusCode: isTimeout && statusCode == 0 ? 408 : statusCode,
        message: DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi tidak valid atau token ditolak server.',
          fallbackMessage: statusCode != 0
              ? 'Gagal mengakses /api/species (kode $statusCode).'
              : 'Terjadi kesalahan saat menguji endpoint /api/species.',
        ),
      );
    } catch (_) {
      return const SpeciesTestResult(
        success: false,
        statusCode: 0,
        message: 'Terjadi kesalahan saat menguji endpoint /api/species.',
      );
    }
  }

  /// Menambah jenis satwa baru melalui POST /api/species (khusus Admin).
  Future<Species> createSpecies(String name) async {
    try {
      final response = await _dioClient.dio.post(
        '/api/species',
        data: {'name': name.trim()},
      );
      final decoded = DioClient.extractResponseMap(response.data);
      final data = DioClient.extractResponseMap(decoded['data']);
      return Species.fromJson(data);
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal menambahkan jenis satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Mengambil daftar satwa dari GET /api/creatures dengan filter opsional.
  Future<List<Creature>> fetchCreatures({
    String? search,
    String? jenis,
    String? sifat,
  }) async {
    try {
      final queryParameters = <String, dynamic>{};
      if (search != null && search.trim().isNotEmpty) {
        queryParameters['search'] = search.trim();
      }
      if (jenis != null && jenis.trim().isNotEmpty) {
        queryParameters['jenis'] = jenis.trim();
      }
      if (sifat != null && sifat.trim().isNotEmpty) {
        queryParameters['sifat'] = sifat.trim();
      }

      final response = await _dioClient.dio.get(
        '/api/creatures',
        queryParameters: queryParameters.isEmpty ? null : queryParameters,
      );

      final decoded = DioClient.extractResponseMap(response.data);
      final rawList = decoded['data'];
      final creatures = <Creature>[];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            creatures.add(Creature.fromJson(item));
          } else if (item is Map) {
            creatures.add(
              Creature.fromJson(
                item.map((k, v) => MapEntry(k.toString(), v)),
              ),
            );
          }
        }
      }
      return creatures;
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal memuat data satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Mengambil detail 1 satwa dari GET /api/creatures/{id}.
  Future<Creature> fetchCreatureById(int id) async {
    try {
      final response = await _dioClient.dio.get('/api/creatures/$id');
      final decoded = DioClient.extractResponseMap(response.data);
      final data = DioClient.extractResponseMap(decoded['data']);
      return Creature.fromJson(data);
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal memuat detail satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Mencatat penampakan satwa via PATCH /api/creatures/{id}/sighting.
  Future<Creature?> recordSighting(int id) async {
    try {
      final response = await _dioClient.dio.patch('/api/creatures/$id/sighting');
      final decoded = DioClient.extractResponseMap(response.data);
      final rawData = decoded['data'];
      if (rawData is Map) {
        return Creature.fromJson(
          rawData.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
      return null;
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal mencatat penampakan satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Menambah satwa baru melalui POST /api/creatures (multipart/form-data).
  Future<Creature> createCreature({
    required String namaPanggilan,
    required String jenisHewan,
    required String sifat,
    required int levelPreman,
    required String ciriKhas,
    required String lapak,
    required String makananFavorit,
    required double latitude,
    required double longitude,
    required Uint8List photoBytes,
    required String photoFilename,
  }) async {
    try {
      final formData = FormData.fromMap({
        'nama_panggilan': namaPanggilan.trim(),
        'jenis_hewan': jenisHewan.trim(),
        'sifat': sifat.trim(),
        'level_preman': levelPreman,
        'ciri_khas': ciriKhas.trim(),
        'lapak': lapak.trim(),
        'makanan_favorit': makananFavorit.trim(),
        'latitude': latitude,
        'longitude': longitude,
        'photo': MultipartFile.fromBytes(
          photoBytes,
          filename: photoFilename,
          contentType: _mediaTypeFromFilename(photoFilename),
        ),
      });

      final response = await _dioClient.dio.post(
        '/api/creatures',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      final decoded = DioClient.extractResponseMap(response.data);
      final data = DioClient.extractResponseMap(decoded['data']);
      return Creature.fromJson(data);
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal menyimpan data satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// Mengubah data satwa melalui PUT /api/creatures/{id} (khusus Admin).
  Future<Creature> updateCreature({
    required int id,
    required String namaPanggilan,
    required String jenisHewan,
    required String sifat,
    required int levelPreman,
    required String ciriKhas,
    required String lapak,
    required String makananFavorit,
    required double latitude,
    required double longitude,
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    try {
      final map = <String, dynamic>{
        'nama_panggilan': namaPanggilan.trim(),
        'jenis_hewan': jenisHewan.trim(),
        'sifat': sifat.trim(),
        'level_preman': levelPreman,
        'ciri_khas': ciriKhas.trim(),
        'lapak': lapak.trim(),
        'makanan_favorit': makananFavorit.trim(),
        'latitude': latitude,
        'longitude': longitude,
      };

      if (photoBytes != null && photoFilename != null) {
        map['photo'] = MultipartFile.fromBytes(
          photoBytes,
          filename: photoFilename,
          contentType: _mediaTypeFromFilename(photoFilename),
        );
      }

      final response = await _dioClient.dio.put(
        '/api/creatures/$id',
        data: FormData.fromMap(map),
        options: Options(contentType: 'multipart/form-data'),
      );
      final decoded = DioClient.extractResponseMap(response.data);
      final data = DioClient.extractResponseMap(decoded['data']);
      return Creature.fromJson(data);
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal memperbarui data satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }

  DioMediaType _mediaTypeFromFilename(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) {
      return DioMediaType('image', 'png');
    }
    if (lower.endsWith('.webp')) {
      return DioMediaType('image', 'webp');
    }
    return DioMediaType('image', 'jpeg');
  }

  /// Menghapus satwa melalui DELETE /api/creatures/{id} (khusus Admin).
  Future<void> deleteCreature(int id) async {
    try {
      await _dioClient.dio.delete('/api/creatures/$id');
    } on DioException catch (e) {
      throw ApiException(
        DioClient.extractErrorMessage(
          e,
          unauthorizedMessage: 'Sesi berakhir. Silakan login kembali.',
          fallbackMessage: 'Gagal menghapus data satwa.',
        ),
        statusCode: e.response?.statusCode,
      );
    }
  }
}

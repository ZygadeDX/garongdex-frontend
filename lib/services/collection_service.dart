import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan daftar ID satwa yang sudah berhasil ditangkap/dikoleksi per akun.
class CollectionService {
  static const String _keyPrefix = 'garongdex_collection_';

  final FlutterSecureStorage _storage;

  CollectionService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  String _keyFor(String username) => '$_keyPrefix${username.toLowerCase()}';

  /// Mengambil kumpulan ID satwa yang sudah dikoleksi oleh [username].
  Future<Set<int>> getCollectedIds(String username) async {
    try {
      final raw = await _storage.read(key: _keyFor(username));
      if (raw == null || raw.isEmpty) return <int>{};
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<num>().map((e) => e.toInt()).toSet();
      }
      return <int>{};
    } catch (_) {
      return <int>{};
    }
  }

  /// Menambahkan [creatureId] ke daftar koleksi [username].
  Future<Set<int>> markAsCollected(String username, int creatureId) async {
    final ids = await getCollectedIds(username);
    ids.add(creatureId);
    try {
      await _storage.write(
        key: _keyFor(username),
        value: jsonEncode(ids.toList()),
      );
    } catch (_) {}
    return ids;
  }
}

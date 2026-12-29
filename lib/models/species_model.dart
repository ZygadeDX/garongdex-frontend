/// Model data jenis satwa dari endpoint GET /api/species.
class Species {
  final int id;
  final String name;
  final DateTime? createdAt;

  const Species({
    required this.id,
    required this.name,
    this.createdAt,
  });

  factory Species.fromJson(Map<String, dynamic> json) {
    return Species(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}

/// Hasil pengujian koneksi endpoint /api/species.
class SpeciesTestResult {
  final bool success;
  final int statusCode;
  final String message;
  final List<Species> speciesList;

  const SpeciesTestResult({
    required this.success,
    required this.statusCode,
    required this.message,
    this.speciesList = const [],
  });
}

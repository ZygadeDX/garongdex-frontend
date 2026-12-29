/// Model data satwa lingkungan dari endpoint /api/creatures.
class Creature {
  final int id;
  final String kodeRegistrasi;
  final String namaPanggilan;
  final String jenisHewan;
  final String sifat;
  final int levelPreman;
  final String ciriKhas;
  final String lapak;
  final String makananFavorit;
  final double? latitude;
  final double? longitude;
  final String? fotoUrl;
  final int jumlahTerlihat;
  final DateTime? terakhirTerlihat;
  final DateTime? createdAt;

  const Creature({
    required this.id,
    required this.kodeRegistrasi,
    required this.namaPanggilan,
    required this.jenisHewan,
    required this.sifat,
    required this.levelPreman,
    required this.ciriKhas,
    required this.lapak,
    required this.makananFavorit,
    this.latitude,
    this.longitude,
    this.fotoUrl,
    this.jumlahTerlihat = 0,
    this.terakhirTerlihat,
    this.createdAt,
  });

  String get displayCode => kodeRegistrasi.isNotEmpty
      ? kodeRegistrasi
      : 'GDX-${id.toString().padLeft(3, '0')}';

  bool get hasCoordinates => latitude != null && longitude != null;

  factory Creature.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final rawSpecies = json['species'];
    final speciesName = rawSpecies is Map
        ? (rawSpecies['name'] ?? '').toString()
        : '';

    return Creature(
      id: id,
      kodeRegistrasi: (json['kode_registrasi'] ??
              json['registration_code'] ??
              'GDX-${id.toString().padLeft(3, '0')}')
          .toString(),
      namaPanggilan:
          (json['nama_panggilan'] ?? json['name'] ?? 'Tanpa Nama').toString(),
      jenisHewan: (json['jenis_hewan'] ??
              json['species_name'] ??
              (speciesName.isNotEmpty ? speciesName : 'Lainnya'))
          .toString(),
      sifat: (json['sifat'] ?? json['temperament'] ?? 'Santuy').toString(),
      levelPreman:
          ((json['level_preman'] ?? json['preman_level'] ?? 1) as num).toInt(),
      ciriKhas: (json['ciri_khas'] ?? json['characteristics'] ?? '-').toString(),
      lapak: (json['lapak'] ?? json['location_name'] ?? '-').toString(),
      makananFavorit:
          (json['makanan_favorit'] ?? json['favorite_food'] ?? '-').toString(),
      latitude: (json['latitude'] ?? json['lat']) != null
          ? ((json['latitude'] ?? json['lat']) as num).toDouble()
          : null,
      longitude: (json['longitude'] ?? json['lng']) != null
          ? ((json['longitude'] ?? json['lng']) as num).toDouble()
          : null,
      fotoUrl: (json['foto_url'] ?? json['photo_url'])?.toString(),
      jumlahTerlihat:
          ((json['jumlah_terlihat'] ?? json['sightings_count'] ?? 0) as num)
              .toInt(),
      terakhirTerlihat: (json['terakhir_terlihat'] ?? json['last_seen']) != null
          ? DateTime.tryParse(
              (json['terakhir_terlihat'] ?? json['last_seen']).toString(),
            )
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Creature copyWith({
    int? jumlahTerlihat,
    DateTime? terakhirTerlihat,
  }) {
    return Creature(
      id: id,
      kodeRegistrasi: kodeRegistrasi,
      namaPanggilan: namaPanggilan,
      jenisHewan: jenisHewan,
      sifat: sifat,
      levelPreman: levelPreman,
      ciriKhas: ciriKhas,
      lapak: lapak,
      makananFavorit: makananFavorit,
      latitude: latitude,
      longitude: longitude,
      fotoUrl: fotoUrl,
      jumlahTerlihat: jumlahTerlihat ?? this.jumlahTerlihat,
      terakhirTerlihat: terakhirTerlihat ?? this.terakhirTerlihat,
      createdAt: createdAt,
    );
  }
}

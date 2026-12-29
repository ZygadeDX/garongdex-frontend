import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../models/creature_model.dart';
import '../models/species_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Form Tambah / Ubah Satwa dengan upload foto, GPS, dan pemilih titik peta.
class CreatureFormScreen extends StatefulWidget {
  final User user;
  final ApiService apiService;
  final List<Species> speciesList;
  final Creature? creature;

  const CreatureFormScreen({
    super.key,
    required this.user,
    required this.apiService,
    required this.speciesList,
    this.creature,
  });

  @override
  State<CreatureFormScreen> createState() => _CreatureFormScreenState();
}

class _CreatureFormScreenState extends State<CreatureFormScreen> {
  static const int _maxPhotoBytes = 2 * 1024 * 1024;
  static const List<String> _sifatOptions = [
    'Preman',
    'Santuy',
    'Manja',
    'Pemalu',
    'Galak',
  ];

  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _ciriController = TextEditingController();
  final _lapakController = TextEditingController();
  final _makananController = TextEditingController();
  final _mapController = MapController();
  final _picker = ImagePicker();

  late List<Species> _speciesList;
  String? _selectedJenis;
  String _selectedSifat = 'Santuy';
  int _levelPreman = 5;

  // Default koordinat Bandung (ULBI) jika GPS belum diambil
  LatLng _selectedPoint = const LatLng(-6.8741, 107.5757);
  bool _hasPickedLocation = false;
  bool _isGettingLocation = false;
  bool _isSubmitting = false;

  Uint8List? _photoBytes;
  String? _photoFilename;

  bool get _isEditing => widget.creature != null;

  @override
  void initState() {
    super.initState();
    _speciesList = List<Species>.from(widget.speciesList);
    final existing = widget.creature;
    if (existing != null) {
      _namaController.text = existing.namaPanggilan;
      _ciriController.text = existing.ciriKhas;
      _lapakController.text = existing.lapak;
      _makananController.text = existing.makananFavorit;
      _selectedJenis = existing.jenisHewan;
      if (_sifatOptions.contains(existing.sifat)) {
        _selectedSifat = existing.sifat;
      }
      _levelPreman = existing.levelPreman.clamp(1, 10);
      if (existing.hasCoordinates) {
        _selectedPoint = LatLng(existing.latitude!, existing.longitude!);
        _hasPickedLocation = true;
      }
    } else if (_speciesList.isNotEmpty) {
      _selectedJenis = _speciesList.first.name;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _ciriController.dispose();
    _lapakController.dispose();
    _makananController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1440,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto melebihi batas maksimal 2 MB.'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoFilename = file.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengambil foto dari perangkat.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _getCurrentGps() async {
    setState(() => _isGettingLocation = true);

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin lokasi ditolak. Silakan pilih titik di peta.'),
            backgroundColor: AppTheme.warningAmber,
          ),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;

      final point = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _selectedPoint = point;
        _hasPickedLocation = true;
      });
      _mapController.move(point, 16);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GPS tidak tersedia. Ketuk peta untuk memilih titik.'),
          backgroundColor: AppTheme.warningAmber,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _showAddSpeciesDialog() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Jenis Satwa'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Nama Jenis Satwa',
              hintText: 'Contoh: Musang',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;

    try {
      final created = await widget.apiService.createSpecies(name);
      if (!mounted) return;
      setState(() {
        _speciesList.add(created);
        _selectedJenis = created.name.isNotEmpty ? created.name : name;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isEditing && _photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto asli satwa wajib dipilih (maks 2 MB).'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    if (_selectedJenis == null || _selectedJenis!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih jenis satwa terlebih dahulu.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final Creature result;
      if (_isEditing) {
        result = await widget.apiService.updateCreature(
          id: widget.creature!.id,
          namaPanggilan: _namaController.text,
          jenisHewan: _selectedJenis!,
          sifat: _selectedSifat,
          levelPreman: _levelPreman,
          ciriKhas: _ciriController.text,
          lapak: _lapakController.text,
          makananFavorit: _makananController.text,
          latitude: _selectedPoint.latitude,
          longitude: _selectedPoint.longitude,
          photoBytes: _photoBytes,
          photoFilename: _photoFilename,
        );
      } else {
        result = await widget.apiService.createCreature(
          namaPanggilan: _namaController.text,
          jenisHewan: _selectedJenis!,
          sifat: _selectedSifat,
          levelPreman: _levelPreman,
          ciriKhas: _ciriController.text,
          lapak: _lapakController.text,
          makananFavorit: _makananController.text,
          latitude: _selectedPoint.latitude,
          longitude: _selectedPoint.longitude,
          photoBytes: _photoBytes!,
          photoFilename: _photoFilename ?? 'garong.jpg',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final speciesNames = <String>{
      ..._speciesList.map((s) => s.name),
      if (_selectedJenis != null && _selectedJenis!.isNotEmpty) _selectedJenis!,
    }.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Data Satwa' : 'Tambah Satwa Baru'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPhotoSection(),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Panggilan Satwa',
                      hintText: 'Contoh: Bang Oyen',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama panggilan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedJenis,
                          decoration: const InputDecoration(
                            labelText: 'Jenis Satwa',
                          ),
                          items: speciesNames
                              .map(
                                (name) => DropdownMenuItem(
                                  value: name,
                                  child: Text(name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedJenis = val),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Jenis wajib dipilih'
                              : null,
                        ),
                      ),
                      if (widget.user.isAdmin) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Tambah Jenis Satwa',
                          onPressed: _showAddSpeciesDialog,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSifat,
                    decoration: const InputDecoration(labelText: 'Sifat'),
                    items: _sifatOptions
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSifat = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Level Preman: $_levelPreman / 10',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Slider(
                            value: _levelPreman.toDouble(),
                            min: 1,
                            max: 10,
                            divisions: 9,
                            label: '$_levelPreman',
                            onChanged: (v) =>
                                setState(() => _levelPreman = v.round()),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _ciriController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ciri Khas',
                      hintText: 'Contoh: Kuping sobek sebelah kiri, ekor pendek',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Ciri khas wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _lapakController,
                    decoration: const InputDecoration(
                      labelText: 'Lapak Nongkrong',
                      hintText: 'Contoh: Parkiran Kantin ULBI',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Lapak wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _makananController,
                    decoration: const InputDecoration(
                      labelText: 'Makanan Favorit',
                      hintText: 'Contoh: Kepala ayam goreng',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Makanan favorit wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _buildLocationPicker(),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppTheme.pureWhite,
                            ),
                          )
                        : Text(
                            _isEditing
                                ? 'Simpan Perubahan'
                                : 'Daftarkan ke GarongDex',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 170,
                child: _photoBytes != null
                    ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                    : (widget.creature?.fotoUrl != null &&
                            widget.creature!.fotoUrl!.isNotEmpty
                        ? Image.network(
                            widget.creature!.fotoUrl!,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: AppTheme.creamDark,
                            child: const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_rounded,
                                    size: 40,
                                    color: AppTheme.forestGreenMedium,
                                  ),
                                  SizedBox(height: 8),
                                  Text('Foto asli satwa (maks 2 MB)'),
                                ],
                              ),
                            ),
                          )),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationPicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Lokasi GPS (Ketuk peta untuk geser pin)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                ),
                TextButton.icon(
                  onPressed: _isGettingLocation ? null : _getCurrentGps,
                  icon: _isGettingLocation
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, size: 18),
                  label: const Text('GPS'),
                ),
              ],
            ),
            Text(
              'Koordinat: ${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}'
              '${_hasPickedLocation ? "" : " (default)"}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 180,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPoint,
                    initialZoom: 15,
                    onTap: (_, point) {
                      setState(() {
                        _selectedPoint = point;
                        _hasPickedLocation = true;
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.ulbi.garongdex',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedPoint,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.errorRed,
                            size: 36,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

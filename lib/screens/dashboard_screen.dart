import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/creature_model.dart';
import '../models/species_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/collection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/garongdex_logo.dart';
import 'creature_detail_screen.dart';
import 'creature_form_screen.dart';
import 'login_screen.dart';

/// Halaman utama GarongDex dengan 4 tab navigasi (Dex, Peta, Profil, Tentang).
class DashboardScreen extends StatefulWidget {
  final User user;
  final AuthService? authService;
  final ApiService? apiService;

  const DashboardScreen({
    super.key,
    required this.user,
    this.authService,
    this.apiService,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const List<String> _sifatOptions = [
    'Preman',
    'Santuy',
    'Manja',
    'Pemalu',
    'Galak',
  ];

  late final AuthService _authService;
  late final ApiService _apiService;
  late final CollectionService _collectionService;
  final TextEditingController _searchController = TextEditingController();

  int _currentIndex = 0;
  bool _isTestingApi = true;
  bool _isLoadingCreatures = true;
  SpeciesTestResult? _speciesTestResult;
  List<Creature> _creatures = const [];
  Set<int> _collectedIds = <int>{};
  String? _creaturesError;

  String? _selectedJenis;
  String? _selectedSifat;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _apiService =
        widget.apiService ?? ApiService(authService: _authService);
    _collectionService = CollectionService();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _testSpeciesEndpoint(),
      _loadCreatures(),
      _loadCollection(),
    ]);
  }

  Future<void> _loadCollection() async {
    final ids =
        await _collectionService.getCollectedIds(widget.user.username);
    if (!mounted) return;
    setState(() {
      _collectedIds = ids;
    });
  }

  Future<void> _testSpeciesEndpoint() async {
    setState(() {
      _isTestingApi = true;
    });

    final result = await _apiService.fetchSpecies();
    if (!mounted) return;
    setState(() {
      _speciesTestResult = result;
      _isTestingApi = false;
    });
  }

  Future<void> _loadCreatures() async {
    setState(() {
      _isLoadingCreatures = true;
      _creaturesError = null;
    });

    try {
      final list = await _apiService.fetchCreatures(
        search: _searchController.text,
        jenis: _selectedJenis,
        sifat: _selectedSifat,
      );
      if (!mounted) return;
      setState(() {
        _creatures = list;
        _isLoadingCreatures = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _creaturesError = e.message;
        _isLoadingCreatures = false;
      });
    }
  }

  Creature? get _bosBesar {
    if (_creatures.isEmpty) return null;
    var top = _creatures.first;
    for (final c in _creatures) {
      if (c.levelPreman > top.levelPreman) {
        top = c;
      }
    }
    return top;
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
      await _apiService.createSpecies(name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jenis satwa "$name" berhasil ditambahkan.'),
          backgroundColor: AppTheme.forestGreenMedium,
        ),
      );
      await _testSpeciesEndpoint();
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

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Keluar dari GarongDex?'),
        content: const Text(
          'Sesi login dan token JWT Anda akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _authService.logout();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(authService: _authService),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildDexTab(),
      _buildCollectionTab(),
      _buildMapTab(),
      _buildProfileTab(),
      _buildAboutTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            Icon(Icons.pets_rounded, size: 24, color: AppTheme.cream),
            SizedBox(width: 10),
            Text(
              'GarongDex',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _loadInitialData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.forestGreen,
              foregroundColor: AppTheme.pureWhite,
              onPressed: () async {
                final created = await Navigator.of(context).push<Creature>(
                  MaterialPageRoute(
                    builder: (_) => CreatureFormScreen(
                      user: widget.user,
                      apiService: _apiService,
                      speciesList:
                          _speciesTestResult?.speciesList ?? const <Species>[],
                    ),
                  ),
                );
                if (created != null) {
                  _loadInitialData();
                }
              },
              icon: const Icon(Icons.add_a_photo_rounded),
              label: const Text('Data Satwa'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded),
            label: 'Dex',
          ),
          NavigationDestination(
            icon: Icon(Icons.catching_pokemon_outlined),
            selectedIcon: Icon(Icons.catching_pokemon_rounded),
            label: 'Koleksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Peta',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline_rounded),
            selectedIcon: Icon(Icons.info_rounded),
            label: 'Tentang',
          ),
        ],
      ),
    );
  }

  Widget _buildDexTab() {
    final isAdmin = widget.user.isAdmin;
    final bosBesar = _bosBesar;

    return RefreshIndicator(
      color: AppTheme.forestGreen,
      onRefresh: _loadInitialData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 96),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildGreetingHeader(isAdmin),
                const SizedBox(height: 14),
                _buildApiStatusCard(isAdmin),
                if (bosBesar != null) ...[
                  const SizedBox(height: 14),
                  _buildBosBesarBanner(bosBesar),
                ],
                const SizedBox(height: 18),
                _buildSearchAndFilters(),
                const SizedBox(height: 16),
                _buildCreatureListSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingHeader(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.forestGreen,
            AppTheme.forestGreenMedium,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.cream.withValues(alpha: 0.2),
            child: Icon(
              isAdmin ? Icons.shield_rounded : Icons.person_rounded,
              color: AppTheme.cream,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${widget.user.displayName}!',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.pureWhite,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${widget.user.username} • ${isAdmin ? "Hak akses penuh" : "Pengintai Warga"}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.cream.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isAdmin ? AppTheme.cream : AppTheme.leafAccent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.user.roleLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isAdmin ? AppTheme.forestGreen : AppTheme.pureWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiStatusCard(bool isAdmin) {
    final result = _speciesTestResult;
    final isSuccess = result?.success == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.eco_rounded,
                  color: AppTheme.forestGreenLight,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Jenis Satwa',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                if (isAdmin)
                  TextButton.icon(
                    onPressed: _showAddSpeciesDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah Jenis'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_isTestingApi)
              const Text(
                'Memuat daftar jenis satwa...',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              )
            else if (result != null && !isSuccess)
              Text(
                result.message,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.errorRed,
                ),
              )
            else if (result != null && result.speciesList.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: result.speciesList
                    .map(
                      (s) => Chip(
                        label: Text(
                          s.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              )
            else
              const Text(
                'Belum ada jenis satwa terdaftar.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBosBesarBanner(Creature bos) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warningAmber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.warningAmber.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.workspace_premium_rounded,
            size: 36,
            color: AppTheme.warningAmber,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BOS BESAR LAPAK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppTheme.warningAmber,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${bos.namaPanggilan} (${bos.jenisHewan}) • Level Preman ${bos.levelPreman}/10',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    final speciesList = _speciesTestResult?.speciesList ?? const <Species>[];

    return Column(
      children: [
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _loadCreatures(),
          decoration: InputDecoration(
            hintText: 'Cari nama panggilan atau lapak satwa...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      _loadCreatures();
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedJenis,
                decoration: const InputDecoration(
                  labelText: 'Jenis Satwa',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Semua')),
                  ...speciesList.map(
                    (s) => DropdownMenuItem(value: s.name, child: Text(s.name)),
                  ),
                ],
                onChanged: (val) {
                  setState(() => _selectedJenis = val);
                  _loadCreatures();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedSifat,
                decoration: const InputDecoration(
                  labelText: 'Sifat',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Semua')),
                  ..._sifatOptions.map(
                    (s) => DropdownMenuItem(value: s, child: Text(s)),
                  ),
                ],
                onChanged: (val) {
                  setState(() => _selectedSifat = val);
                  _loadCreatures();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCreatureListSection() {
    if (_isLoadingCreatures) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_creaturesError != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 40, color: AppTheme.errorRed),
              const SizedBox(height: 10),
              Text(_creaturesError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadCreatures,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_creatures.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.pets_rounded,
                size: 44,
                color: AppTheme.forestGreenMedium,
              ),
              const SizedBox(height: 10),
              const Text(
                'Belum ada data satwa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Data satwa dari /api/creatures masih kosong atau tidak cocok dengan filter.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _creatures.map((creature) {
        final isCollected = _collectedIds.contains(creature.id);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 56,
                child: creature.fotoUrl != null && creature.fotoUrl!.isNotEmpty
                    ? Image.network(
                        creature.fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: AppTheme.creamDark,
                          child: const Icon(Icons.pets_rounded),
                        ),
                      )
                    : Container(
                        color: AppTheme.creamDark,
                        child: const Icon(Icons.pets_rounded),
                      ),
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    '${creature.namaPanggilan} (${creature.displayCode})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (isCollected)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.leafAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Sudah Dikoleksi',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.forestGreenMedium,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Text(
              '${creature.jenisHewan} • ${creature.sifat} • Preman ${creature.levelPreman}/10\nLapak: ${creature.lapak}',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => CreatureDetailScreen(
                    creature: creature,
                    user: widget.user,
                    apiService: _apiService,
                    speciesList:
                        _speciesTestResult?.speciesList ?? const <Species>[],
                    isCollected: isCollected,
                    collectionService: _collectionService,
                  ),
                ),
              );
              _loadCreatures();
              _loadCollection();
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCollectionTab() {
    final collectedCreatures =
        _creatures.where((c) => _collectedIds.contains(c.id)).toList();
    final total = _creatures.length;
    final progress = total > 0 ? collectedCreatures.length / total : 0.0;

    return RefreshIndicator(
      color: AppTheme.forestGreen,
      onRefresh: _loadInitialData,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.catching_pokemon_rounded,
                        color: AppTheme.forestGreenLight,
                        size: 26,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Koleksi GarongDex: ${collectedCreatures.length} / $total Satwa',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: AppTheme.creamDark,
                      color: AppTheme.forestGreenLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (collectedCreatures.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.catching_pokemon_outlined,
                      size: 48,
                      color: AppTheme.forestGreenMedium,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Belum ada satwa di koleksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Buka detail satwa di tab Dex lalu tekan "Tangkap Penampakan!" untuk mengoleksinya.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...collectedCreatures.map(
              (creature) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: creature.fotoUrl != null &&
                              creature.fotoUrl!.isNotEmpty
                          ? Image.network(
                              creature.fotoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppTheme.creamDark,
                                child: const Icon(Icons.pets_rounded),
                              ),
                            )
                          : Container(
                              color: AppTheme.creamDark,
                              child: const Icon(Icons.pets_rounded),
                            ),
                    ),
                  ),
                  title: Text(
                    '${creature.namaPanggilan} (${creature.displayCode})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Sudah Dikoleksi • Terlihat ${creature.jumlahTerlihat}x\nLapak: ${creature.lapak}',
                  ),
                  trailing: const Icon(
                    Icons.verified_rounded,
                    color: AppTheme.forestGreenLight,
                  ),
                  onTap: () async {
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => CreatureDetailScreen(
                          creature: creature,
                          user: widget.user,
                          apiService: _apiService,
                          speciesList: _speciesTestResult?.speciesList ??
                              const <Species>[],
                          isCollected: true,
                          collectionService: _collectionService,
                        ),
                      ),
                    );
                    _loadCreatures();
                    _loadCollection();
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMapTab() {
    final mapped = _creatures.where((c) => c.hasCoordinates).toList();
    final center = mapped.isNotEmpty
        ? LatLng(mapped.first.latitude!, mapped.first.longitude!)
        : const LatLng(-6.8741, 107.5757);

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.ulbi.garongdex',
            ),
            MarkerLayer(
              markers: mapped
                  .map(
                    (c) => Marker(
                      point: LatLng(c.latitude!, c.longitude!),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _showMapCreaturePreview(c),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.forestGreen,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.pureWhite,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.pets_rounded,
                            color: AppTheme.pureWhite,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        Positioned(
          top: 14,
          left: 14,
          right: 14,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.map_rounded, color: AppTheme.forestGreen),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Peta Lapak • ${mapped.length} satwa terpetakan',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showMapCreaturePreview(Creature creature) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: creature.fotoUrl != null &&
                            creature.fotoUrl!.isNotEmpty
                        ? Image.network(
                            creature.fotoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AppTheme.creamDark,
                              child: const Icon(Icons.pets_rounded),
                            ),
                          )
                        : Container(
                            color: AppTheme.creamDark,
                            child: const Icon(Icons.pets_rounded),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${creature.namaPanggilan} (${creature.displayCode})',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${creature.jenisHewan} • ${creature.sifat}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lapak: ${creature.lapak}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: creature.levelPreman >= 8
                        ? AppTheme.errorRed.withValues(alpha: 0.12)
                        : AppTheme.forestGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Preman ${creature.levelPreman}/10',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: creature.levelPreman >= 8
                          ? AppTheme.errorRed
                          : AppTheme.forestGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final parentContext = this.context;
                Navigator.of(context).pop();
                await Navigator.of(parentContext).push(
                  MaterialPageRoute(
                    builder: (_) => CreatureDetailScreen(
                      creature: creature,
                      user: widget.user,
                      apiService: _apiService,
                      speciesList:
                          _speciesTestResult?.speciesList ?? const <Species>[],
                      isCollected: _collectedIds.contains(creature.id),
                      collectionService: _collectionService,
                    ),
                  ),
                );
                _loadCreatures();
                _loadCollection();
              },
              child: const Text('Buka KTP Garong'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akun Aktif',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const Divider(height: 20),
                Text('Nama: ${widget.user.displayName}'),
                Text('Username: @${widget.user.username}'),
                Text('Role: ${widget.user.roleLabel}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ValueListenableBuilder<ThemeMode>(
            valueListenable: AppTheme.themeModeNotifier,
            builder: (context, mode, _) {
              final isDark = mode == ThemeMode.dark;
              return SwitchListTile(
                title: const Text('Mode Gelap (Dark Mode)'),
                subtitle: const Text('Ubah tampilan tema aplikasi'),
                value: isDark,
                onChanged: (value) {
                  AppTheme.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _handleLogout,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.errorRed,
            side: BorderSide(color: AppTheme.errorRed.withValues(alpha: 0.5)),
            minimumSize: const Size(double.infinity, 50),
          ),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar (Logout)'),
        ),
      ],
    );
  }

  Widget _buildAboutTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                GarongDexLogo(size: 72, showTagline: true),
                SizedBox(height: 16),
                Text(
                  'Aplikasi Pendataan, Pemetaan, dan Pelaporan Penampakan Satwa Lingkungan Berbasis Flutter dan REST API.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.5),
                ),
                Divider(height: 28),
                Text(
                  'Versi 1.0.0\nStack: Flutter • Dio • Go REST API • Supabase',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 12),
        Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tim Pengembang (D4 Teknik Informatika ULBI)',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                Divider(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Icon(Icons.person_rounded)),
                  title: Text('Muhammad Arif Rivaldi'),
                  subtitle: Text('NPM: 714240008'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Icon(Icons.person_rounded)),
                  title: Text('Rashid Al Savero'),
                  subtitle: Text('NPM: 714240006'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

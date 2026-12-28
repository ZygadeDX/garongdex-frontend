import 'package:flutter/material.dart';

import '../models/species_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

/// Halaman Dashboard GarongDex setelah login berhasil.
/// Menyesuaikan menu berdasarkan role pengguna (Admin / Warga)
/// serta menguji koneksi autentikasi ke endpoint GET /api/species.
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
  late final AuthService _authService;
  late final ApiService _apiService;

  bool _isTestingApi = true;
  SpeciesTestResult? _speciesTestResult;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _apiService =
        widget.apiService ?? ApiService(authService: _authService);
    _testSpeciesEndpoint();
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

  void _showFeaturePlaceholder(String title, String description) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.forestGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: AppTheme.forestGreen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.user.isAdmin;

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
            tooltip: 'Logout',
            onPressed: _handleLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.forestGreen,
        onRefresh: _testSpeciesEndpoint,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildGreetingHeader(isAdmin),
                  const SizedBox(height: 16),
                  _buildAuthAndApiStatusCard(),
                  const SizedBox(height: 24),
                  Text(
                    isAdmin
                        ? 'Menu Pengelolaan (Admin)'
                        : 'Menu Layanan (Warga)',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildRoleMenuGrid(isAdmin),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _handleLogout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                      side: BorderSide(
                        color: AppTheme.errorRed.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text(
                      'Keluar (Logout)',
                      style: TextStyle(fontWeight: FontWeight.w600),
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

  Widget _buildGreetingHeader(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.all(20),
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
        boxShadow: [
          BoxShadow(
            color: AppTheme.forestGreen.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppTheme.cream.withValues(alpha: 0.2),
                child: Icon(
                  isAdmin ? Icons.shield_rounded : Icons.person_rounded,
                  color: AppTheme.cream,
                  size: 28,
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
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.pureWhite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@${widget.user.username}',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.cream.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              _buildRoleBadge(isAdmin),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.pureWhite.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  size: 18,
                  color: AppTheme.cream,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAdmin
                        ? 'Hak akses penuh: kelola data satwa & jenis satwa.'
                        : 'Hak akses warga: lihat data satwa & panduan jenis satwa.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.cream.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(bool isAdmin) {
    return Container(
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
    );
  }

  Widget _buildAuthAndApiStatusCard() {
    final result = _speciesTestResult;
    final isSuccess = result?.success == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isTestingApi
                      ? Icons.sync_rounded
                      : (isSuccess
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_off_rounded),
                  color: _isTestingApi
                      ? AppTheme.forestGreenMedium
                      : (isSuccess
                          ? AppTheme.forestGreenLight
                          : AppTheme.errorRed),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Status Autentikasi & Koneksi API',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _isTestingApi ? null : _testSpeciesEndpoint,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Uji Ulang'),
                ),
              ],
            ),
            const Divider(height: 20),
            _buildStatusRow(
              label: 'Status Autentikasi',
              value: 'Terautentikasi (JWT tersimpan aman)',
              valueColor: AppTheme.forestGreenMedium,
            ),
            const SizedBox(height: 8),
            _buildStatusRow(
              label: 'Endpoint Pengujian',
              value: 'GET /api/species',
              valueColor: AppTheme.textPrimary,
            ),
            const SizedBox(height: 8),
            if (_isTestingApi)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Menguji koneksi JWT ke /api/species...',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else if (result != null) ...[
              _buildStatusRow(
                label: 'Koneksi Backend',
                value: isSuccess
                    ? 'Terhubung (HTTP ${result.statusCode})'
                    : 'Gagal (HTTP ${result.statusCode})',
                valueColor:
                    isSuccess ? AppTheme.forestGreenLight : AppTheme.errorRed,
              ),
              const SizedBox(height: 6),
              Text(
                result.message,
                style: TextStyle(
                  fontSize: 13,
                  color: isSuccess ? AppTheme.textSecondary : AppTheme.errorRed,
                ),
              ),
              if (isSuccess && result.speciesList.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Jenis Satwa Terdaftar (${result.speciesList.length}):',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: result.speciesList
                      .map(
                        (s) => Chip(
                          label: Text(
                            s.name,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                          backgroundColor: AppTheme.cream,
                          side: BorderSide(
                            color: AppTheme.forestGreenMedium
                                .withValues(alpha: 0.25),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 145,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleMenuGrid(bool isAdmin) {
    final items = <_MenuCardData>[
      if (isAdmin) ...[
        _MenuCardData(
          title: 'Kelola Data Satwa',
          subtitle: 'Tambah, ubah, dan pantau data satwa lingkungan',
          icon: Icons.pets_rounded,
          badge: 'Admin',
          onTap: () => _showFeaturePlaceholder(
            'Kelola Data Satwa',
            'Menu pengelolaan data satwa (Admin) terhubung ke endpoint /api/creatures. Modul CRUD akan dikembangkan pada tahap berikutnya.',
          ),
        ),
        _MenuCardData(
          title: 'Kelola Jenis Satwa',
          subtitle: 'Atur daftar kategori jenis satwa',
          icon: Icons.category_rounded,
          badge: 'Admin',
          onTap: () => _showFeaturePlaceholder(
            'Kelola Jenis Satwa',
            'Saat ini tersedia ${_speciesTestResult?.speciesList.length ?? 0} jenis satwa dari endpoint /api/species.',
          ),
        ),
      ] else ...[
        _MenuCardData(
          title: 'Data Satwa',
          subtitle: 'Lihat daftar & sebaran satwa di sekitar lingkungan',
          icon: Icons.pets_rounded,
          badge: 'Warga',
          onTap: () => _showFeaturePlaceholder(
            'Data Satwa Lingkungan',
            'Sebagai Warga, Anda dapat melihat data satwa yang telah didata di lingkungan sekitar melalui endpoint /api/creatures.',
          ),
        ),
        _MenuCardData(
          title: 'Jenis Satwa',
          subtitle: 'Lihat daftar klasifikasi jenis satwa',
          icon: Icons.eco_rounded,
          badge: 'Lihat',
          onTap: () => _showFeaturePlaceholder(
            'Daftar Jenis Satwa',
            'Terdapat ${_speciesTestResult?.speciesList.length ?? 0} jenis satwa yang dikenali di sistem GarongDex.',
          ),
        ),
      ],
      _MenuCardData(
        title: 'Profil Pengguna',
        subtitle: '${widget.user.displayName} • Role ${widget.user.roleLabel}',
        icon: Icons.account_circle_rounded,
        badge: widget.user.roleLabel,
        onTap: () => _showFeaturePlaceholder(
          'Profil Pengguna',
          'Nama: ${widget.user.displayName}\nUsername: ${widget.user.username}\nRole: ${widget.user.roleLabel}\nStatus: Terautentikasi',
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 1;
        if (crossAxisCount == 1) {
          return Column(
            children: items
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildMenuCard(item),
                  ),
                )
                .toList(),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (_, index) => _buildMenuCard(items[index]),
        );
      },
    );
  }

  Widget _buildMenuCard(_MenuCardData item) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.forestGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  item.icon,
                  color: AppTheme.forestGreen,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.creamDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.badge,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuCardData {
  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final VoidCallback onTap;

  const _MenuCardData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badge,
    required this.onTap,
  });
}

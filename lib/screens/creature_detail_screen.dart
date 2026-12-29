import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/creature_model.dart';
import '../models/species_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/collection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/catch_sighting_dialog.dart';
import 'creature_form_screen.dart';

/// Halaman Detail "KTP Garong" dengan kartu flip 3D dan fitur Tangkap Penampakan.
class CreatureDetailScreen extends StatefulWidget {
  final Creature creature;
  final User user;
  final ApiService apiService;
  final List<Species> speciesList;
  final bool isCollected;
  final CollectionService? collectionService;

  const CreatureDetailScreen({
    super.key,
    required this.creature,
    required this.user,
    required this.apiService,
    this.speciesList = const [],
    this.isCollected = false,
    this.collectionService,
  });

  @override
  State<CreatureDetailScreen> createState() => _CreatureDetailScreenState();
}

class _CreatureDetailScreenState extends State<CreatureDetailScreen>
    with SingleTickerProviderStateMixin {
  late Creature _creature;
  late final AnimationController _flipController;
  late final CollectionService _collectionService;
  late bool _isCollected;
  bool _isBackVisible = false;
  bool _isCatching = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _creature = widget.creature;
    _isCollected = widget.isCollected;
    _collectionService = widget.collectionService ?? CollectionService();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (_isBackVisible) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _isBackVisible = !_isBackVisible;
    });
  }

  Future<void> _handleCatchSighting() async {
    setState(() {
      _isCatching = true;
    });

    final updated = await showGeneralDialog<Creature?>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Tangkap Penampakan',
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) {
        return CatchSightingDialog(
          creature: _creature,
          onRecordSighting: () => widget.apiService.recordSighting(_creature.id),
        );
      },
    );

    if (updated != null) {
      await _collectionService.markAsCollected(
        widget.user.username,
        _creature.id,
      );
    }

    if (!mounted) return;
    setState(() {
      if (updated != null) {
        _creature = updated;
        _isCollected = true;
      }
      _isCatching = false;
    });
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Data Satwa?'),
        content: Text(
          'Data "${_creature.namaPanggilan}" (${_creature.displayCode}) akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      await widget.apiService.deleteCreature(_creature.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('KTP ${_creature.displayCode}'),
        actions: [
          if (widget.user.isAdmin) ...[
            IconButton(
              tooltip: 'Ubah Satwa',
              onPressed: () async {
                final updated = await Navigator.of(context).push<Creature>(
                  MaterialPageRoute(
                    builder: (_) => CreatureFormScreen(
                      user: widget.user,
                      apiService: widget.apiService,
                      speciesList: widget.speciesList,
                      creature: _creature,
                    ),
                  ),
                );
                if (updated != null && mounted) {
                  setState(() => _creature = updated);
                }
              },
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Hapus Satwa',
              onPressed: _isDeleting ? null : _handleDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ketuk kartu untuk membalik (${_isBackVisible ? "Sisi Belakang" : "Sisi Depan"})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _toggleFlip,
                  child: AnimatedBuilder(
                    animation: _flipController,
                    builder: (context, _) {
                      final angle = _flipController.value * math.pi;
                      final showBack = angle > math.pi / 2;
                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(angle),
                        child: showBack
                            ? Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()..rotateY(math.pi),
                                child: _buildBackCard(),
                              )
                            : _buildFrontCard(),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _isCatching ? null : _handleCatchSighting,
                  icon: _isCatching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.pureWhite,
                          ),
                        )
                      : const Icon(Icons.catching_pokemon_rounded),
                  label: Text(
                    _isCatching
                        ? 'Mencatat Penampakan...'
                        : 'Tangkap Penampakan!',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFrontCard() {
    final premanRatio = (_creature.levelPreman.clamp(1, 10)) / 10.0;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.forestGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _creature.displayCode,
                        style: const TextStyle(
                          color: AppTheme.pureWhite,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (_isCollected) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.leafAccent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.leafAccent,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 13,
                              color: AppTheme.forestGreenMedium,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Sudah Dikoleksi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.forestGreenMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                Chip(
                  label: Text(_creature.sifat),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: _creature.fotoUrl != null &&
                        _creature.fotoUrl!.isNotEmpty
                    ? Image.network(
                        _creature.fotoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _buildFallbackPhoto(),
                      )
                    : _buildFallbackPhoto(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _creature.namaPanggilan,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _creature.jenisHewan,
              style: const TextStyle(
                fontSize: 14.5,
                color: AppTheme.forestGreenMedium,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Level Preman',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_creature.levelPreman}/10',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: premanRatio,
                minHeight: 10,
                backgroundColor: AppTheme.creamDark,
                color: _creature.levelPreman >= 8
                    ? AppTheme.errorRed
                    : AppTheme.forestGreenMedium,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.visibility_rounded, size: 18),
                const SizedBox(width: 6),
                Text(
                  'Total Penampakan: ${_creature.jumlahTerlihat}x',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Lapak • ${_creature.displayCode}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.forestGreen,
              ),
            ),
            const Divider(height: 22),
            _infoRow('Ciri Khas', _creature.ciriKhas),
            _infoRow('Lapak Nongkrong', _creature.lapak),
            _infoRow('Makanan Favorit', _creature.makananFavorit),
            _infoRow(
              'Koordinat GPS',
              _creature.hasCoordinates
                  ? '${_creature.latitude!.toStringAsFixed(5)}, ${_creature.longitude!.toStringAsFixed(5)}'
                  : 'Belum ada koordinat',
            ),
            _infoRow(
              'Terakhir Terlihat',
              _creature.terakhirTerlihat != null
                  ? _creature.terakhirTerlihat!
                      .toLocal()
                      .toString()
                      .substring(0, 16)
                  : 'Belum tercatat',
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackPhoto() {
    return Container(
      color: AppTheme.creamDark,
      child: const Center(
        child: Icon(
          Icons.pets_rounded,
          size: 54,
          color: AppTheme.forestGreenMedium,
        ),
      ),
    );
  }
}

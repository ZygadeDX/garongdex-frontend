import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/creature_model.dart';
import '../theme/app_theme.dart';

/// Arena penangkapan interaktif ala Pokémon GO:
/// 1. Menampilkan peluang tangkap (%) berdasarkan level_preman.
/// 2. Pengguna melempar GarongBall ke arah foto satwa.
/// 3. Bola bergoyang; satwa bisa lepas sesuai peluang gagal, atau tertangkap ("GOTCHA!").
class CatchSightingDialog extends StatefulWidget {
  final Creature creature;
  final Future<Creature?> Function() onRecordSighting;

  const CatchSightingDialog({
    super.key,
    required this.creature,
    required this.onRecordSighting,
  });

  @override
  State<CatchSightingDialog> createState() => _CatchSightingDialogState();
}

enum _CatchPhase { ready, flying, shaking, escaped, caught, failed }

class _CatchSightingDialogState extends State<CatchSightingDialog>
    with TickerProviderStateMixin {
  static const double _targetYOffset = -115;
  static const double _ballStartYOffset = 135;

  final math.Random _random = math.Random();

  late final AnimationController _idleController;
  late final AnimationController _flyController;
  late final AnimationController _shakeController;
  late final AnimationController _gotchaController;

  _CatchPhase _phase = _CatchPhase.ready;
  Offset _dragOffset = const Offset(0, _ballStartYOffset);
  Offset _launchStartOffset = const Offset(0, _ballStartYOffset);

  Creature? _updatedCreature;
  String? _errorMessage;
  int _shakeCount = 0;
  String _hintText = 'Tahan & lempar bola ke arah satwa!';

  /// Peluang berhasil tangkap berdasarkan level_preman (1 -> 90%, ..., 10 -> 45%).
  int get _catchChancePercent =>
      95 - (widget.creature.levelPreman.clamp(1, 10) * 5);

  Color get _chanceColor {
    if (_catchChancePercent >= 75) return AppTheme.leafAccent;
    if (_catchChancePercent >= 55) return AppTheme.warningAmber;
    return AppTheme.errorRed;
  }

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _flyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _gotchaController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _idleController.dispose();
    _flyController.dispose();
    _shakeController.dispose();
    _gotchaController.dispose();
    super.dispose();
  }

  void _onBallPanUpdate(DragUpdateDetails details) {
    if (_phase != _CatchPhase.ready) return;
    setState(() {
      _dragOffset = Offset(
        (_dragOffset.dx + details.delta.dx).clamp(-120.0, 120.0),
        (_dragOffset.dy + details.delta.dy).clamp(-170.0, 175.0),
      );
    });
  }

  void _onBallPanEnd(DragEndDetails details) {
    if (_phase != _CatchPhase.ready) return;

    final velocityY = details.velocity.pixelsPerSecond.dy;
    final draggedHighEnough = _dragOffset.dy < _ballStartYOffset - 75;
    final swipedUpFast =
        velocityY < -240 && _dragOffset.dy < _ballStartYOffset - 15;

    if (draggedHighEnough || swipedUpFast) {
      _launchBall();
    } else {
      setState(() {
        _dragOffset = const Offset(0, _ballStartYOffset);
        _hintText = 'Lempar lebih kuat ke atas ke arah satwa!';
      });
    }
  }

  Future<void> _launchBall() async {
    setState(() {
      _phase = _CatchPhase.flying;
      _launchStartOffset = _dragOffset;
      _errorMessage = null;
    });

    // Fase 1: Bola terbang menuju target satwa
    await _flyController.forward(from: 0);
    if (!mounted) return;

    // Tentukan apakah tangkapan berhasil berdasarkan peluang level_preman
    final isCaught = _random.nextInt(100) < _catchChancePercent;
    final shakesNeeded = isCaught ? 3 : (_random.nextBool() ? 1 : 2);

    // Hanya panggil API PATCH /sighting jika tangkapan berhasil
    Future<Creature?>? apiFuture;
    if (isCaught) {
      apiFuture = widget.onRecordSighting().then<Creature?>((value) {
        return value;
      }).catchError((Object e) {
        _errorMessage = e.toString();
        return null;
      });
    }

    // Fase 2: Bola bergoyang
    setState(() => _phase = _CatchPhase.shaking);
    for (var i = 1; i <= shakesNeeded; i++) {
      if (!mounted) return;
      setState(() => _shakeCount = i);
      await _shakeController.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }

    if (!isCaught) {
      if (!mounted) return;
      setState(() => _phase = _CatchPhase.escaped);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      setState(() {
        _phase = _CatchPhase.ready;
        _dragOffset = const Offset(0, _ballStartYOffset);
        _hintText =
            '${widget.creature.namaPanggilan} lepas! Lempar lagi!';
      });
      return;
    }

    final result = await apiFuture;
    if (!mounted) return;

    if (_errorMessage != null) {
      setState(() => _phase = _CatchPhase.failed);
      return;
    }

    setState(() {
      _updatedCreature = result ??
          widget.creature.copyWith(
            jumlahTerlihat: widget.creature.jumlahTerlihat + 1,
            terakhirTerlihat: DateTime.now(),
          );
      _phase = _CatchPhase.caught;
    });
    await _gotchaController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.84),
      child: SafeArea(
        child: Stack(
          children: [
            if (_phase == _CatchPhase.ready)
              Positioned(
                top: 12,
                right: 12,
                child: IconButton(
                  tooltip: 'Batal',
                  onPressed: () => Navigator.of(context).pop(null),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppTheme.pureWhite,
                    size: 28,
                  ),
                ),
              ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCatchRateBadge(),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 370,
                        width: double.infinity,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (_phase == _CatchPhase.ready ||
                                _phase == _CatchPhase.flying ||
                                _phase == _CatchPhase.escaped)
                              _buildTargetCreature(),
                            if (_phase == _CatchPhase.ready)
                              _buildAimGuide(),
                            if (_phase == _CatchPhase.ready)
                              _buildDraggableBall(),
                            if (_phase == _CatchPhase.flying)
                              _buildFlyingBall(),
                            if (_phase == _CatchPhase.shaking)
                              _buildShakingBall(),
                            if (_phase == _CatchPhase.caught)
                              _buildGotchaBurst(),
                            if (_phase == _CatchPhase.failed)
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 80,
                                color: AppTheme.errorRed,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStatusText(),
                      if (_phase == _CatchPhase.caught ||
                          _phase == _CatchPhase.failed) ...[
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop(
                              _phase == _CatchPhase.caught
                                  ? _updatedCreature
                                  : null,
                            );
                          },
                          child: Text(
                            _phase == _CatchPhase.caught ? 'Mantap!' : 'Tutup',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatchRateBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _chanceColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _chanceColor, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 18, color: _chanceColor),
          const SizedBox(width: 6),
          Text(
            'Peluang Tangkap: $_catchChancePercent% • Preman ${widget.creature.levelPreman}/10',
            style: TextStyle(
              color: _chanceColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetCreature() {
    return AnimatedBuilder(
      animation: Listenable.merge([_idleController, _flyController]),
      builder: (context, child) {
        final bobY = _phase == _CatchPhase.ready
            ? math.sin(_idleController.value * math.pi) * -8
            : 0.0;
        final absorbProgress = _phase == _CatchPhase.flying
            ? ((_flyController.value - 0.68) / 0.32).clamp(0.0, 1.0)
            : 0.0;
        final scale = 1.0 - absorbProgress * 0.85;
        final opacity = 1.0 - absorbProgress;

        return Transform.translate(
          offset: Offset(0, _targetYOffset + bobY),
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 146,
            height: 146,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _chanceColor.withValues(alpha: 0.85),
                width: 3,
              ),
            ),
          ),
          Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.cream, width: 3),
              color: AppTheme.forestGreenMedium,
              boxShadow: [
                BoxShadow(
                  color: _chanceColor.withValues(alpha: 0.35),
                  blurRadius: 18,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: widget.creature.fotoUrl != null &&
                    widget.creature.fotoUrl!.isNotEmpty
                ? Image.network(
                    widget.creature.fotoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.pets_rounded,
                      size: 56,
                      color: AppTheme.pureWhite,
                    ),
                  )
                : const Icon(
                    Icons.pets_rounded,
                    size: 56,
                    color: AppTheme.pureWhite,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAimGuide() {
    return AnimatedBuilder(
      animation: _idleController,
      builder: (context, _) {
        final offsetY = 15 - (_idleController.value * 16);
        return Transform.translate(
          offset: Offset(0, offsetY),
          child: Icon(
            Icons.keyboard_double_arrow_up_rounded,
            size: 36,
            color: AppTheme.cream.withValues(alpha: 0.45),
          ),
        );
      },
    );
  }

  Widget _buildDraggableBall() {
    return Transform.translate(
      offset: _dragOffset,
      child: GestureDetector(
        onPanUpdate: _onBallPanUpdate,
        onPanEnd: _onBallPanEnd,
        child: const _GarongBall(size: 82, glow: true),
      ),
    );
  }

  Widget _buildFlyingBall() {
    return AnimatedBuilder(
      animation: _flyController,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_flyController.value);
        final currentX = _launchStartOffset.dx * (1 - t);
        final currentY = _launchStartOffset.dy +
            (_targetYOffset - _launchStartOffset.dy) * t;
        final scale = 1.0 - (t * 0.25);
        final angle = t * math.pi * 3;
        return Transform.translate(
          offset: Offset(currentX, currentY),
          child: Transform.scale(
            scale: scale,
            child: Transform.rotate(
              angle: angle,
              child: child,
            ),
          ),
        );
      },
      child: const _GarongBall(size: 82),
    );
  }

  Widget _buildShakingBall() {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final angle = math.sin(t * math.pi * 2) * 0.34;
        final lift = -math.sin(t * math.pi).abs() * 10;
        return Transform.translate(
          offset: Offset(0, lift),
          child: Transform.rotate(
            angle: angle,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
      child: const _GarongBall(size: 88, glow: true),
    );
  }

  Widget _buildGotchaBurst() {
    return AnimatedBuilder(
      animation: _gotchaController,
      builder: (context, _) {
        final t = Curves.easeOutBack.transform(_gotchaController.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < 6; i++)
              Transform.translate(
                offset: Offset(
                  math.cos((i * math.pi / 3) - math.pi / 6) * (74 * t),
                  math.sin((i * math.pi / 3) - math.pi / 6) * (74 * t),
                ),
                child: Opacity(
                  opacity:
                      (1.0 - (_gotchaController.value * 0.25)).clamp(0.0, 1.0),
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.amberAccent.shade200,
                    size: 30 * t.clamp(0.4, 1.2),
                  ),
                ),
              ),
            Transform.scale(
              scale: t.clamp(0.7, 1.05),
              child: const _GarongBall(size: 92, caught: true),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusText() {
    switch (_phase) {
      case _CatchPhase.ready:
        return Column(
          children: [
            Text(
              widget.creature.namaPanggilan,
              style: const TextStyle(
                color: AppTheme.pureWhite,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _hintText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.cream,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      case _CatchPhase.flying:
        return Text(
          'Menangkap ${widget.creature.namaPanggilan}...',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.pureWhite,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        );
      case _CatchPhase.shaking:
        return Text(
          'Mencatat penampakan... ($_shakeCount/3)',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.cream,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        );
      case _CatchPhase.escaped:
        return Text(
          'Oh tidak! ${widget.creature.namaPanggilan} kabur dari bola!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.warningAmber,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        );
      case _CatchPhase.caught:
        final count = _updatedCreature?.jumlahTerlihat ??
            widget.creature.jumlahTerlihat + 1;
        return Column(
          children: [
            const Text(
              'GOTCHA!',
              style: TextStyle(
                color: Colors.amberAccent,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${widget.creature.namaPanggilan} tercatat di GarongDex!\nTotal terlihat: ${count}x',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.pureWhite,
                fontSize: 14.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      case _CatchPhase.failed:
        return Text(
          _errorMessage ?? 'Gagal mencatat penampakan.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.pureWhite,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        );
    }
  }
}

/// Bola tangkap khas GarongDex (hijau hutan + putih + tombol tapak satwa).
class _GarongBall extends StatelessWidget {
  final double size;
  final bool glow;
  final bool caught;

  const _GarongBall({
    required this.size,
    this.glow = false,
    this.caught = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (caught ? Colors.amberAccent : AppTheme.leafAccent)
                .withValues(alpha: glow || caught ? 0.55 : 0.25),
            blurRadius: glow || caught ? 22 : 10,
            spreadRadius: glow || caught ? 3 : 0,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              children: [
                Expanded(
                  child: Container(color: AppTheme.forestGreenLight),
                ),
                Container(
                  height: size * 0.1,
                  color: AppTheme.textPrimary,
                ),
                Expanded(
                  child: Container(color: AppTheme.pureWhite),
                ),
              ],
            ),
            Container(
              width: size * 0.34,
              height: size * 0.34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: caught ? Colors.amberAccent : AppTheme.pureWhite,
                border: Border.all(
                  color: AppTheme.textPrimary,
                  width: size * 0.06,
                ),
              ),
              child: Icon(
                Icons.pets_rounded,
                size: size * 0.16,
                color: AppTheme.forestGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

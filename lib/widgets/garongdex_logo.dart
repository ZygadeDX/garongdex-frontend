import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Identitas visual / logo GarongDex bertema satwa dan alam.
class GarongDexLogo extends StatelessWidget {
  final double size;
  final bool showTagline;
  final bool lightMode;

  const GarongDexLogo({
    super.key,
    this.size = 68,
    this.showTagline = false,
    this.lightMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = lightMode
        ? AppTheme.pureWhite
        : (isDark ? AppTheme.cream : AppTheme.forestGreen);
    final subtitleColor = lightMode
        ? AppTheme.cream.withValues(alpha: 0.9)
        : (isDark ? Colors.white70 : AppTheme.textSecondary);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.forestGreen,
                AppTheme.forestGreenLight,
              ],
            ),
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: [
              BoxShadow(
                color: AppTheme.forestGreen.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            border: Border.all(
              color: AppTheme.cream.withValues(alpha: 0.6),
              width: 2,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: size * 0.14,
                right: size * 0.14,
                child: Icon(
                  Icons.eco_rounded,
                  size: size * 0.28,
                  color: AppTheme.cream.withValues(alpha: 0.85),
                ),
              ),
              Icon(
                Icons.pets_rounded,
                size: size * 0.48,
                color: AppTheme.pureWhite,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'GarongDex',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: titleColor,
            letterSpacing: -0.5,
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            'Kenali, Data, dan Lestarikan Satwa di Sekitar Kita',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: subtitleColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

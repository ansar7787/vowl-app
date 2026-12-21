import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';

/// Flat 120 FPS Swiss Bento concentric geometric medallion artwork (`<= 85` lines).
class TrophyMedallionArtwork extends StatelessWidget {
  final TrophyMetadata metadata;
  final bool isEarned;
  final double size;

  const TrophyMedallionArtwork({
    super.key,
    required this.metadata,
    required this.isEarned,
    this.size = 48.0,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;

    if (!isEarned) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.bentoCompartment,
          border: Border.all(color: tokens.border, width: 1.5),
        ),
        child: Center(
          child: Icon(metadata.icon, size: size * 0.44, color: tokens.textDisabled),
        ),
      );
    }

    final visuals = TierVisuals.forTier(metadata.tier, isDark);
    final Color ringColor;
    final Color fillColor;
    final Color iconColor;

    if (metadata.isLegendary) {
      ringColor = isDark ? AppColors.amber400 : AppColors.amber600;
      fillColor = isDark ? const Color(0xFF2E1A05) : const Color(0xFFFEF3C7);
      iconColor = isDark ? AppColors.amber400 : const Color(0xFF92400E);
    } else if (metadata.category == 'streak' || metadata.category == 'milestones') {
      ringColor = visuals.ringColor;
      fillColor = visuals.fillColor;
      iconColor = visuals.iconColor;
    } else {
      final cat = CategoryColors.forCategory(metadata.category);
      ringColor = CategoryColors.accessibleAccent(cat, isDark: isDark);
      fillColor = ringColor.withValues(alpha: isDark ? 0.16 : 0.10);
      iconColor = ringColor;
    }

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fillColor,
        border: Border.all(color: ringColor, width: 1.8),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ringColor.withValues(alpha: 0.4), width: 1.0),
        ),
        child: Center(
          child: Icon(metadata.icon, size: size * 0.44, color: iconColor),
        ),
      ),
    );
  }
}

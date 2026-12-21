import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';

/// Compact Swiss Bento goal-accelerator card for the closest unearned trophy (`<= 125` lines).
class NextInReachRadar extends StatelessWidget {
  final String badgeId;
  final double progress;
  final UserEntity? user;

  const NextInReachRadar({
    super.key,
    required this.badgeId,
    required this.progress,
    this.user,
  });

  void _practice(BuildContext context, TrophyMetadata meta) {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
    const validCategories = {
      'speaking',
      'listening',
      'reading',
      'writing',
      'grammar',
      'vocabulary',
      'accent',
      'roleplay',
      'elitemastery',
    };
    final cat = meta.category.toLowerCase().trim();
    if (validCategories.contains(cat)) {
      context.push('${AppRouter.categoryGamesRoute}?category=$cat');
    } else {
      context.go(AppRouter.gamesRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final meta = TrophyMetadata.forId(badgeId);
    final raw = CategoryColors.forCategory(meta.category);
    final catAccent = CategoryColors.accessibleAccent(raw, isDark: isDark);
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    final ratioText = meta.getProgressLabel(user, user?.badges ?? const []);

    return VowlBentoCard(
      borderRadius: 16,
      borderColor: catAccent,
      padding: const EdgeInsets.all(12),
      onTap: () => _practice(context, meta),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: catAccent.withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: catAccent),
            ),
            child: Icon(meta.icon, size: 19, color: catAccent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.tr('profile.next_in_reach', fallback: 'CLOSEST TROPHY'),
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: catAccent,
                      ),
                    ),
                    Text(
                      '$pct% · $ratioText',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meta.name,
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                VowlProgressBar(
                  progress: progress.clamp(0.05, 1.0),
                  height: 4,
                  activeColor: catAccent,
                  trackColor: tokens.divider,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: indigoAccent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              context.tr('common.play_short', fallback: 'Play'),
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

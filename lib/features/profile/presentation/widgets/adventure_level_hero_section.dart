import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_level_hero_telemetry.dart';

/// Clean-White Swiss Bento hero & telemetry card for `/level-details`.
class AdventureLevelHeroSection extends StatelessWidget {
  final UserEntity user;

  const AdventureLevelHeroSection({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    const xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInLevel = xpPerLevel > 0 ? (user.totalExp % xpPerLevel) : 0;
    final progress = xpPerLevel > 0 ? (xpInLevel / xpPerLevel).clamp(0.0, 1.0) : 0.0;
    final xpNeeded = (xpPerLevel - xpInLevel).clamp(0, xpPerLevel);
    final nextLevel = user.level + 1;
    final percent = (progress * 100).round();

    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    BadgeData? currentTier;
    BadgeData? nextBounty;
    for (final badge in BadgeConstants.badges) {
      if (user.level >= (badge.minLevel ?? 0)) {
        currentTier = badge;
      } else {
        nextBounty ??= badge;
      }
    }

    final tierIcon = currentTier?.icon ?? LucideIcons.compass;
    final tierInk = currentTier?.accessibleInk(isDark: isDark) ?? indigoAccent;
    final rankLabel = ProfileRankHelper.resolveRankTitle(context, user.level);
    final totalXpFormatted = NumberFormat.decimalPattern().format(user.totalExp);

    return VowlBentoCard(
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tierInk.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tierInk.withValues(alpha: 0.28)),
                      ),
                      child: Icon(tierIcon, color: tierInk, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                context.tr('adventure.level_eyebrow', fallback: 'ADVENTURE LEVEL'),
                                softWrap: true,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textSecondary,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              AdventureHeroPill(
                                label: rankLabel,
                                ink: indigoAccent,
                                bg: indigoAccent.withValues(alpha: isDark ? 0.18 : 0.10),
                              ),
                              if (user.isDoubleXPActive)
                                AdventureHeroPill(
                                  label: '2x XP',
                                  ink: emeraldAccent,
                                  bg: emeraldAccent.withValues(alpha: isDark ? 0.18 : 0.10),
                                )
                              else if (user.hasPermanentXPBoost)
                                AdventureHeroPill(
                                  label: '1.1x XP',
                                  ink: goldAccent,
                                  bg: goldAccent.withValues(alpha: isDark ? 0.18 : 0.10),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Level ${user.level}',
                            softWrap: true,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              letterSpacing: -0.4,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$xpInLevel / $xpPerLevel XP',
                        softWrap: true,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: indigoAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                VowlProgressBar(
                  progress: progress,
                  height: 8,
                  activeColor: indigoAccent,
                  semanticsLabel: 'Level ${user.level} XP progress',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$totalXpFormatted Total XP',
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => GoRouter.maybeOf(context)?.push(AppRouter.adventureXPRoute),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.tr('adventure.xp_log_link', fallback: 'XP Log'),
                                style: textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: indigoAccent,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                                size: 16,
                                color: indigoAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          AdventureLevelTelemetryStrip(
            nextLevel: nextLevel,
            xpNeeded: xpNeeded,
            nextBounty: nextBounty,
            goldAccent: goldAccent,
          ),
        ],
      ),
    );
  }
}

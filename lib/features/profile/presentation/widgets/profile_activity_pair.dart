import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/pages/arena_stats_screen.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Symmetric 2-up Clean Swiss Bento KPI pair (`[Trophies | 1v1 Arena]`) (`<= 215` lines).
class ProfileActivityPair extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const ProfileActivityPair({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final trophies = ProfileRankHelper.resolveTrophySummary(user);
    final nextBadge = trophies.nextTarget;
    final nextBadgeTitle = nextBadge == null
        ? context.tr('trophy.all_unlocked', fallback: 'All Unlocked!')
        : context.tr(nextBadge.nameKey, fallback: nextBadge.fallbackTitle);

    final totalDuels = user.duelWins + user.duelLosses;
    final winRate = totalDuels > 0 ? ((user.duelWins / totalDuels) * 100).round() : 0;
    final duelsToday = ArenaStatsScreen.calculateDailyDuelsPlayedToday(user);

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    final trophiesCell = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap: () {
        onHaptic();
        context.push(AppRouter.trophyRoomRoute);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_rounded, size: 15, color: amberAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.tr('profile.trophies_eyebrow', fallback: 'TROPHIES'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: amberAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${trophies.earned}/${trophies.total}',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nextBadge != null ? 'Next: $nextBadgeTitle' : nextBadgeTitle,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          VowlProgressBar(
            progress: trophies.nextRatio,
            height: 4,
            activeColor: amberAccent,
            trackColor: tokens.divider,
          ),
        ],
      ),
    );

    final arenaCell = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      backgroundColor: tokens.bentoCompartment,
      onTap: () {
        onHaptic();
        Navigator.of(context, rootNavigator: true).push(
          ArenaStatsScreen.route(user: user),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(LucideIcons.swords, size: 15, color: indigoAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.tr('profile.arena_eyebrow', fallback: '1V1 ARENA'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: indigoAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            totalDuels > 0 ? '$winRate% Win' : '0 Duels',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${user.duelWins}W · ${user.duelLosses}L · $duelsToday today',
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('profile.arena_enter_cta', fallback: 'Arena Stats ›'),
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: indigoAccent,
            ),
          ),
        ],
      ),
    );

    if (stackCols) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [trophiesCell, const SizedBox(height: 10), arenaCell],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: trophiesCell),
          const SizedBox(width: 10),
          Expanded(child: arenaCell),
        ],
      ),
    );
  }
}

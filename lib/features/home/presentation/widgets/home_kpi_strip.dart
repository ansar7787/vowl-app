import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_helpers.dart';
import 'package:vowl/features/home/presentation/widgets/home_kpi_cell_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_skill_pulse_resolver.dart';

/// Symmetric 2-column Swiss Bento KPI strip (`Global Rank | Focus Skill`).
///
/// Left cell surfaces Worldwide All-Time rank (`/leaderboard?tab=global`) so it
/// never duplicates the Weekly League strip in `HomeDailyGoalCard`. Both cells
/// share identical 4-row baseline architecture (`eyebrow`, `18sp` headline, `4px`
/// `VowlProgressBar`, `1-line` action footer) so `IntrinsicHeight` leaves zero
/// blank gaps. Stacks vertically on narrow (`< 310dp`) or `>= 1.45x` screens.
class HomeKpiStrip extends StatelessWidget {
  final UserEntity user;
  final int? globalRank;
  final ({int? nextRank, int? xpToNext})? rankChase;
  final double? allTimeProgress;
  final bool isRankLoading;
  final bool rankLoadFailed;
  final VoidCallback? onRetryRank;
  final VoidCallback? onLeaderboardReturned;

  const HomeKpiStrip({
    super.key,
    required this.user,
    required this.globalRank,
    required this.rankChase,
    this.allTimeProgress,
    required this.isRankLoading,
    required this.rankLoadFailed,
    this.onRetryRank,
    this.onLeaderboardReturned,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandIndigo = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final weakest = WeakestSkillPillar.resolve(context, user);
    final weakestAccent = CategoryColors.accessibleAccent(
      CategoryColors.forCategory(weakest.questType.name),
      isDark: isDark,
    );

    final headlineStyle = textTheme.titleMedium?.copyWith(
      fontSize: 15,
      height: 1.15,
      fontWeight: FontWeight.w900,
      color: tokens.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: -0.2,
    );

    final isNewUser = user.totalLevelsCompleted == 0 && user.totalExp == 0;
    final isTopOne = !isNewUser && globalRank == 1;
    final String rankHeadline;
    final String rankSubStat;
    final String rankStatus;
    final double leftProgress;
    final VoidCallback onLeftTap;
    final globalRoute = '${AppRouter.leaderboardRoute}?tab=global';

    if (isNewUser) {
      rankHeadline = context.tr(
        'home.day1_skill_check_short',
        fallback: 'Skill Check',
      );
      rankSubStat = '${CategoryGamesLogic.formatNumber(user.totalExp)} XP';
      rankStatus = context.tr(
        'home.start_lesson_1_status',
        fallback: 'Start Lesson 1',
      );
      leftProgress = 0.0;
      onLeftTap = () => ContinueLearningHelpers.launchPrimaryTarget(
        context,
        user: user,
        target: ResumeTargetResolver.resolvePrimary(user),
        shouldPlayStreakFlame: false,
      );
    } else if (rankLoadFailed && globalRank == null) {
      rankHeadline = context.tr('home.rank_unavailable_short', fallback: '#—');
      rankSubStat = '${CategoryGamesLogic.formatNumber(user.totalExp)} XP';
      rankStatus = context.tr(
        'home.rank_retry_status',
        fallback: 'Tap to retry',
      );
      leftProgress = 0.0;
      onLeftTap = onRetryRank ?? () => context.push(globalRoute);
    } else {
      rankHeadline = globalRank != null
          ? '#${CategoryGamesLogic.formatNumber(globalRank!)}'
          : (isRankLoading ? '#…' : '#—');
      rankSubStat = '${CategoryGamesLogic.formatNumber(user.totalExp)} XP';
      if (isTopOne) {
        rankStatus = context.tr(
          'home.global_champion_status',
          fallback: '#1 Worldwide',
        );
        leftProgress = 1.0;
      } else if (rankChase?.nextRank != null &&
          rankChase?.xpToNext != null &&
          rankChase!.xpToNext! > 0) {
        rankStatus = context.tr(
          'home.overtake_rank_status',
          args: [
            rankChase!.nextRank!.toString(),
            CategoryGamesLogic.formatNumber(rankChase!.xpToNext!),
          ],
          fallback:
              'Pass #${rankChase!.nextRank!} (+${CategoryGamesLogic.formatNumber(rankChase!.xpToNext!)} XP)',
        );
        leftProgress = allTimeProgress ?? 0.0;
      } else {
        rankStatus = context.tr(
          'home.worldwide_standings_status',
          fallback: 'Worldwide standings',
        );
        leftProgress = allTimeProgress ?? 0.0;
      }
      onLeftTap = () async {
        await context.push(globalRoute);
        onLeaderboardReturned?.call();
      };
    }

    Future<void> openGlobalLeaderboard() async {
      await context.push(globalRoute);
      onLeaderboardReturned?.call();
    }

    Widget buildCellPair({required bool expandBody}) {
      final leftCell = KpiCellCard(
        backgroundColor: tokens.surface,
        dotColor: isTopOne ? emeraldInk : brandIndigo,
        eyebrowLabel: context.tr(
          'home.global_rank_kpi_label',
          fallback: 'GLOBAL RANK',
        ),
        chevronColor: indigoInk,
        headline: KpiHeadlineRow(
          primary: rankHeadline,
          trailing: rankSubStat,
          primaryStyle: headlineStyle,
          trailingColor: tokens.textSecondary,
          textTheme: textTheme,
        ),
        progress: leftProgress,
        progressColor: isTopOne ? emeraldInk : brandIndigo,
        statusLine: rankStatus,
        statusColor: isTopOne ? emeraldInk : tokens.textSecondary,
        bottomLabel: context.tr(
          'home.all_time_global_link',
          fallback: 'All-Time Global ›',
        ),
        bottomColor: isTopOne ? emeraldInk : indigoInk,
        onBottomTap: openGlobalLeaderboard,
        expandBody: expandBody,
        onTap: onLeftTap,
      );

      final focusStatus = weakest.completedLevels == 0
          ? context.tr(
              'home.focus_start_lv1_label',
              fallback: 'Start Lv.1 — Boost',
            )
          : context.tr(
              'home.focus_progress_boost_label',
              args: [
                weakest.completedLevels.toString(),
                weakest.totalLevels.toString(),
              ],
              fallback:
                  '${weakest.completedLevels}/${weakest.totalLevels} — Boost',
            );

      final focusDone = weakest.percent >= 100;
      final rightCell = KpiCellCard(
        backgroundColor: tokens.surface,
        dotColor: weakestAccent,
        eyebrowLabel: context.tr(
          'home.focus_skill_kpi_label',
          fallback: 'FOCUS SKILL',
        ),
        chevronColor: indigoInk,
        headline: KpiHeadlineRow(
          primary: weakest.label,
          trailing: '${weakest.percent}%',
          primaryStyle: headlineStyle,
          trailingColor: tokens.textSecondary,
          textTheme: textTheme,
        ),
        progress: weakest.ratio,
        progressColor: focusDone ? emeraldInk : brandIndigo,
        statusLine: focusStatus,
        statusColor: focusDone ? emeraldInk : tokens.textSecondary,
        bottomLabel: context.tr(
          'home.skill_report_link',
          fallback: 'Skill Report ›',
        ),
        bottomColor: indigoInk,
        onBottomTap: () => context.push(AppRouter.progressDashboardRoute),
        expandBody: expandBody,
        onTap: () => context.push(
          '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(weakest.primaryCategory)}',
        ),
      );

      if (!expandBody) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [leftCell, const SizedBox(height: 10), rightCell],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: leftCell),
            const SizedBox(width: 10),
            Expanded(child: rightCell),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final isStacked = constraints.maxWidth < 310 || scale >= 1.45;
        return buildCellPair(expandBody: !isStacked);
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/utils/home_ritual_service.dart';

/// Compact 7-column Monday–Sunday Swiss Bento habit cells for `HomeDailyGoalCard`.
class DailyGoalWeekDots extends StatelessWidget {
  final List<RitualWeekDay> days;
  final Color primaryColor;
  final Color successColor;

  const DailyGoalWeekDots({
    super.key,
    required this.days,
    required this.primaryColor,
    required this.successColor,
  });

  @override
  Widget build(BuildContext context) {
    final doneCount = days.where((d) => d.isCompleted).length;
    return Semantics(
      label: context.tr(
        'home.week_dots_a11y',
        args: [doneCount.toString(), days.length.toString()],
        fallback: '$doneCount of ${days.length} active days this week',
      ),
      child: Row(
        children: [
          for (int i = 0; i < days.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _WeekDayCell(
                day: days[i],
                primaryColor: primaryColor,
                successColor: successColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekDayCell extends StatelessWidget {
  final RitualWeekDay day;
  final Color primaryColor;
  final Color successColor;

  const _WeekDayCell({
    required this.day,
    required this.primaryColor,
    required this.successColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final activeColor = successColor;
    final errorColor = tokens.error;
    final isDoneOrRestored = day.isCompleted || day.isRestored;
    final isMissed = !isDoneOrRestored && day.isMissed;

    final Color borderColor;
    if (isMissed) {
      borderColor = errorColor;
    } else if (day.isToday) {
      borderColor = isDoneOrRestored ? activeColor : primaryColor;
    } else if (isDoneOrRestored) {
      borderColor = activeColor.withValues(alpha: 0.45);
    } else {
      borderColor = tokens.border;
    }

    final Color labelColor;
    if (isMissed) {
      labelColor = errorColor;
    } else if (isDoneOrRestored) {
      labelColor = successColor;
    } else if (day.isToday) {
      labelColor = primaryColor;
    } else {
      labelColor = tokens.textTertiary;
    }

    final Color indicatorColor;
    if (isMissed) {
      indicatorColor = errorColor;
    } else if (isDoneOrRestored) {
      indicatorColor = activeColor;
    } else if (day.isToday) {
      indicatorColor = Colors.transparent;
    } else {
      indicatorColor = tokens.divider;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: isDoneOrRestored ? tokens.bentoCompartment : tokens.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor,
          width: day.isToday && !isDoneOrRestored ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day.shortLabel,
            maxLines: 1,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10,
              height: 1.1,
              fontWeight: (day.isToday || isDoneOrRestored || isMissed)
                  ? FontWeight.w800
                  : FontWeight.w600,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2.5),
              color: indicatorColor,
              border: (!isDoneOrRestored && !isMissed && day.isToday)
                  ? Border.all(color: primaryColor, width: 1.5)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Edge-to-edge Monday–Sunday Weekly XP & Weekly League overtake bar.
class DailyGoalWeeklyBar extends StatelessWidget {
  final int weeklyXp;
  final int activeDays;
  final int? globalRank;
  final ({int? nextRank, int? xpToNext})? rankChase;
  final Color indigoInk;
  final Color emeraldInk;
  final VoidCallback? onLeaderboardReturned;

  const DailyGoalWeeklyBar({
    super.key,
    required this.weeklyXp,
    required this.activeDays,
    required this.globalRank,
    required this.rankChase,
    required this.indigoInk,
    required this.emeraldInk,
    this.onLeaderboardReturned,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final hasChase =
        rankChase?.nextRank != null &&
        rankChase?.xpToNext != null &&
        rankChase!.xpToNext! > 0;
    final isLeader = !hasChase && globalRank == 1 && weeklyXp > 0;

    final String rightLabel;
    final String route;
    if (hasChase) {
      rightLabel = context.tr(
        'home.overtake_rank_cta',
        args: [
          rankChase!.nextRank!.toString(),
          CategoryGamesLogic.formatNumber(rankChase!.xpToNext!),
        ],
        fallback:
            'Pass #${rankChase!.nextRank!} (+${CategoryGamesLogic.formatNumber(rankChase!.xpToNext!)} XP) ›',
      );
      route = AppRouter.leaderboardRoute;
    } else if (isLeader) {
      rightLabel = context.tr(
        'home.weekly_leader_cta',
        fallback: '#1 this week ›',
      );
      route = AppRouter.leaderboardRoute;
    } else {
      rightLabel = context.tr(
        'home.week_active_cta',
        args: [activeDays.toString()],
        fallback: '$activeDays/7 days active ›',
      );
      route = weeklyXp > 0
          ? AppRouter.progressDashboardRoute
          : AppRouter.leaderboardRoute;
    }

    return InkWell(
      onTap: () async {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().selection();
        }
        await context.push(route);
        if (route == AppRouter.leaderboardRoute) {
          onLeaderboardReturned?.call();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr(
                  'home.this_week_xp_summary',
                  args: [CategoryGamesLogic.formatNumber(weeklyXp)],
                  fallback:
                      'This week: ${CategoryGamesLogic.formatNumber(weeklyXp)} XP',
                ),
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                rightLabel,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  color: isLeader ? emeraldInk : indigoInk,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

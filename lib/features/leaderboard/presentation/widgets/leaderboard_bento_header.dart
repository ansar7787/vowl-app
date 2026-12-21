import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/leaderboard/domain/entities/leaderboard_timeframe.dart';

/// Compact sticky Clean Swiss Bento command bar for `/ranks` and `/leaderboard`
/// containing Back navigation (when pushed), Sunday Reset telemetry,
/// Prizes & Winners sheet button, and `Weekly League | All-Time` switch.
class LeaderboardBentoHeader extends StatelessWidget {
  final LeaderboardTimeframe timeframe;
  final bool showBackButton;
  final ValueChanged<LeaderboardTimeframe> onTimeframeChanged;
  final VoidCallback onOpenPrizesSheet;

  const LeaderboardBentoHeader({
    super.key,
    required this.timeframe,
    required this.showBackButton,
    required this.onTimeframeChanged,
    required this.onOpenPrizesSheet,
  });

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  String _formatSundayReset() {
    final now = DateTime.now().toUtc();
    final daysUntilSun = (7 - now.weekday) % 7;
    final resetAt = DateTime.utc(
      now.year,
      now.month,
      now.day + daysUntilSun,
      23,
      59,
      59,
    );
    final diff = resetAt.difference(now);
    if (diff.isNegative) return '0h';
    final d = diff.inDays;
    final h = diff.inHours % 24;
    if (d > 0) return '${d}d ${h}h';
    return '${diff.inHours}h ${diff.inMinutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final isWeekly = timeframe == LeaderboardTimeframe.thisWeek;

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wrapTopActions =
        MediaQuery.sizeOf(context).width < 360 || textScale >= 1.5;

    final titlePart = Row(
      mainAxisSize: wrapTopActions ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (showBackButton) ...[
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  _haptic();
                  if (context.canPop()) { context.pop(); } else { context.go(AppRouter.homeRoute); }
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border, width: 1.0)),
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: tokens.textPrimary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Container(width: 8, height: 8, decoration: BoxDecoration(color: indigoAccent, borderRadius: BorderRadius.circular(2.5))),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            context.tr('nav.ranks', fallback: 'Ranks'),
            softWrap: true,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary, letterSpacing: -0.3),
          ),
        ),
      ],
    );

    final rightCluster = Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (isWeekly)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(8), border: Border.all(color: tokens.border, width: 1.0)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule_rounded, size: 13, color: tokens.textSecondary),
                const SizedBox(width: 4),
                Text(
                  _formatSundayReset(),
                  style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
          ),
        Semantics(
          button: true,
          label: context.tr('leaderboard.prizes_winners', fallback: 'Prizes & Winners'),
          child: Material(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                _haptic();
                onOpenPrizesSheet();
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border, width: 1.0)),
                child: Icon(Icons.emoji_events_outlined, size: 18, color: amberAccent),
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wrapTopActions) ...[
            titlePart,
            const SizedBox(height: 8),
            Align(alignment: AlignmentDirectional.centerEnd, child: rightCluster),
          ] else
            Row(
              children: [
                Expanded(child: titlePart),
                const SizedBox(width: 8),
                rightCluster,
              ],
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: context.tr(
                    'leaderboard.weekly_league_tab',
                    fallback: 'Weekly League',
                  ),
                  selected: isWeekly,
                  activeBg: indigoAccent,
                  onTap: () {
                    if (!isWeekly) {
                      _haptic();
                      onTimeframeChanged(LeaderboardTimeframe.thisWeek);
                    }
                  },
                ),
                _SegmentTab(
                  label: context.tr(
                    'leaderboard.all_time_tab',
                    fallback: 'All-Time',
                  ),
                  selected: !isWeekly,
                  activeBg: indigoAccent,
                  onTap: () {
                    if (isWeekly) {
                      _haptic();
                      onTimeframeChanged(LeaderboardTimeframe.allTime);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeBg;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: selected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? Colors.white : tokens.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

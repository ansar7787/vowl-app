import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact Swiss Bento coin + filled check chip displayed in `DailyGoalHeaderBar`
/// once the day's Daily Bonus amount is known.
class DailyGoalClaimedCoinChip extends StatelessWidget {
  final int coins;
  final bool isOpen;
  final Color emeraldInk;
  final VoidCallback onTap;

  const DailyGoalClaimedCoinChip({
    super.key,
    required this.coins,
    required this.isOpen,
    required this.emeraldInk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: context.tr(
        'home.bonus_receipt_toggle_a11y',
        fallback: 'Toggle Daily Bonus details',
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isOpen ? emeraldInk : tokens.border,
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VowlCoinIcon(size: 12),
              const SizedBox(width: 4),
              Text(
                '+$coins',
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.check_circle_rounded,
                size: 12,
                color: emeraldInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daily XP bar, optional evening streak urgency, and Clean Swiss Bento milestone cue.
class DailyGoalXpSection extends StatelessWidget {
  final int todayXp;
  final int targetXp;
  final bool goalReached;
  final double progress;
  final bool isEveningUrgency;
  final int currentStreak;
  final int hoursLeftToday;
  final Color barColor;
  final Color indigoInk;
  final Color emeraldInk;
  final Color amberInk;

  const DailyGoalXpSection({
    super.key,
    required this.todayXp,
    required this.targetXp,
    required this.goalReached,
    required this.progress,
    required this.isEveningUrgency,
    required this.currentStreak,
    required this.hoursLeftToday,
    required this.barColor,
    required this.indigoInk,
    required this.emeraldInk,
    required this.amberInk,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final extraXp = todayXp - targetXp;
    final String cueLabel = goalReached
        ? (extraXp > 0
              ? context.tr(
                  'home.daily_goal_bonus_cue',
                  args: [extraXp.toString()],
                  fallback: 'Goal hit — +$extraXp bonus XP today ✓',
                )
              : context.tr(
                  'home.daily_goal_done_cue',
                  fallback: 'Daily 30 XP goal completed ✓',
                ))
        : (todayXp > 0
              ? context.tr(
                  'home.daily_goal_remaining_cue',
                  args: [(targetXp - todayXp).toString()],
                  fallback: '+${targetXp - todayXp} XP left for daily goal',
                )
              : context.tr(
                  'home.daily_goal_start_cue',
                  fallback: '10 XP logs today, 30 XP hits daily goal',
                ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isEveningUrgency) ...[
          Text(
            context.tr(
              'home.evening_streak_urgency',
              args: [currentStreak.toString(), hoursLeftToday.toString()],
              fallback: 'Save ${currentStreak}d streak (${hoursLeftToday}h left)',
            ),
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              color: amberInk,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
        ],
        VowlProgressBar(
          progress: progress,
          height: 7,
          activeColor: barColor,
          trackColor: tokens.divider,
        ),
        const SizedBox(height: 5),
        Text(
          cueLabel,
          softWrap: true,
          style: textTheme.labelSmall?.copyWith(
            height: 1.15,
            color: goalReached
                ? emeraldInk
                : (todayXp > 0 ? indigoInk : tokens.textSecondary),
            fontWeight: (goalReached || todayXp > 0)
                ? FontWeight.w700
                : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

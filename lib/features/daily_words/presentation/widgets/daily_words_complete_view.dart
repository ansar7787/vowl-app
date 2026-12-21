import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

typedef _MetricData = ({Widget icon, String label, String value, Color color});

/// Clean-White 2027 Swiss Bento completion summary for `/daily-words`.
class DailyWordsCompleteView extends StatelessWidget {
  final int day;
  final String theme;
  final int learnedCount;
  final int reviewCount;
  final int totalWords;
  final int streak;
  final int longestStreak;
  final int totalWordsLearned;
  final bool isReplay;
  final int xpReward;
  final int coinReward;
  final VoidCallback onOpenWordBank;
  final VoidCallback onRestart;
  final VoidCallback onDone;

  const DailyWordsCompleteView({
    super.key,
    this.day = 1,
    this.theme = '',
    required this.learnedCount,
    required this.reviewCount,
    required this.totalWords,
    this.streak = 0,
    this.longestStreak = 0,
    this.totalWordsLearned = 0,
    this.isReplay = false,
    this.xpReward = 5,
    this.coinReward = 10,
    required this.onOpenWordBank,
    required this.onRestart,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emerald = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amber = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigo = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final subtitleText = theme.isNotEmpty
        ? context.tr(
            'daily_words.complete_desc_theme',
            fallback: 'Day $day · $theme · $totalWords/$totalWords words finished',
            args: ['$day', theme, '$totalWords', '$totalWords'],
          )
        : context.tr(
            'daily_words.complete_desc',
            fallback: 'You finished all $totalWords words for Day $day.',
            args: ['$totalWords', '$day'],
          );

    final metrics = <_MetricData>[
      (
        icon: Icon(LucideIcons.check, size: 14, color: emerald),
        label: context.tr('daily_words.mastered_today', fallback: 'Got It'),
        value: '$learnedCount',
        color: emerald,
      ),
      (
        icon: Icon(LucideIcons.rotateCcw, size: 14, color: amber),
        label: context.tr('daily_words.queued_review', fallback: 'Review Later'),
        value: '$reviewCount',
        color: amber,
      ),
      if (isReplay) ...[
        (
          icon: Icon(LucideIcons.layers, size: 14, color: indigo),
          label: context.tr('daily_words.total_banked', fallback: 'Words Banked'),
          value: '$totalWordsLearned',
          color: indigo,
        ),
        (
          icon: Icon(LucideIcons.award, size: 14, color: amber),
          label: context.tr('daily_words.best_streak', fallback: 'Best Streak'),
          value: '${longestStreak > 0 ? longestStreak : streak}d',
          color: tokens.textPrimary,
        ),
      ] else ...[
        (
          icon: Icon(LucideIcons.zap, size: 14, color: indigo),
          label: context.tr('daily_words.xp_bonus', fallback: 'XP Bonus'),
          value: '+$xpReward XP',
          color: indigo,
        ),
        (
          icon: const VowlCoinIcon(size: 15),
          label: context.tr('daily_words.coins_earned', fallback: 'Coins'),
          value: '+$coinReward',
          color: tokens.textPrimary,
        ),
      ],
    ];

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: VowlBentoCard(
                borderRadius: 18,
                borderColor: emerald,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(color: emerald, borderRadius: BorderRadius.circular(16)),
                            alignment: Alignment.center,
                            child: const Icon(LucideIcons.checkCircle2, color: Colors.white, size: 30),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _StatusPill(
                                label: context.tr('daily_words.complete_badge', fallback: 'WORDS COMPLETE'),
                                color: emerald,
                                backgroundColor: tokens.successContainer,
                              ),
                              if (streak > 0)
                                _StatusPill(
                                  icon: LucideIcons.flame,
                                  label: '$streak ${context.tr('daily_words.streak_label', fallback: 'Day Streak')}',
                                  color: amber,
                                  backgroundColor: tokens.bentoCompartment,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr('daily_words.session_complete', fallback: 'Daily Set Complete'),
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.headlineSmall?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitleText,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.labelLarge?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 18),
                          _PairRow(left: metrics[0], right: metrics[1], bg: tokens.bentoCompartment),
                          const SizedBox(height: 10),
                          _PairRow(left: metrics[2], right: metrics[3], bg: tokens.bentoCompartment),
                        ],
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: tokens.border),
                    Container(
                      color: tokens.bentoCompartment,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VowlBentoButton(
                            label: context.tr('daily_words.done_home', fallback: 'Back to Home'),
                            backgroundColor: emerald,
                            foregroundColor: Colors.white,
                            borderRadius: 14,
                            minHeight: 50,
                            onTap: onDone,
                          ),
                          const SizedBox(height: 10),
                          VowlBentoButton(
                            label: context.tr('word_bank.title', fallback: 'Open Word Bank'),
                            backgroundColor: tokens.surface,
                            foregroundColor: tokens.textPrimary,
                            borderColor: tokens.border,
                            borderRadius: 14,
                            minHeight: 46,
                            onTap: onOpenWordBank,
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: onRestart,
                            child: Text(
                              context.tr('daily_words.practice_again', fallback: 'Practice Today Again'),
                              style: textTheme.labelLarge?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!VowlMotion.shouldReduceMotion(context))
          const Positioned.fill(child: IgnorePointer(child: GameConfetti())),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;
  final Color backgroundColor;

  const _StatusPill({this.icon, required this.label, required this.color, required this.backgroundColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 0.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _PairRow extends StatelessWidget {
  final _MetricData left;
  final _MetricData right;
  final Color bg;

  const _PairRow({required this.left, required this.right, required this.bg});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    Widget tile(_MetricData data) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 74),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: tokens.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                data.icon,
                const SizedBox(width: 5),
                Expanded(
                  child: Text(data.label, softWrap: true, style: textTheme.labelMedium?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(data.value, softWrap: true, style: textTheme.headlineSmall?.copyWith(color: data.color, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
    return Row(children: [Expanded(child: tile(left)), const SizedBox(width: 10), Expanded(child: tile(right))]);
  }
}

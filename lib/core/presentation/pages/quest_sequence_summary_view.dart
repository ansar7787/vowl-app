import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean Swiss Bento completion telemetry summary card for [QuestSequencePage].
class QuestSequenceSummaryView extends StatelessWidget {
  final String sequenceTitle;
  final int roundsCount;
  final VoidCallback onFinish;

  const QuestSequenceSummaryView({
    super.key,
    required this.sequenceTitle,
    required this.roundsCount,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(18),
      borderColor: emeraldAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: emeraldAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 24,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'quest_sequence.completed_title',
                        fallback: 'QUEST COMPLETED!',
                      ),
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      context.tr(
                        'quest_sequence.all_parts_done',
                        fallback: '$roundsCount/$roundsCount rounds finished',
                      ),
                      softWrap: true,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: emeraldAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'quest_sequence.completed_description',
              args: [sequenceTitle],
              fallback:
                  'You completed $sequenceTitle! All earned XP and coins are saved.',
            ),
            softWrap: true,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          VowlBentoButton(
            label: context.tr(
              'quest_sequence.claim_rewards_button',
              fallback: 'FINISH & RETURN',
            ),
            backgroundColor: emeraldAccent,
            onTap: onFinish,
          ),
        ],
      ),
    );
  }
}

/// Clean Swiss Bento fallback when a quest sequence resolves to zero rounds.
class QuestSequenceEmptyView extends StatelessWidget {
  final Color accent;
  final VoidCallback onBack;

  const QuestSequenceEmptyView({super.key, required this.accent, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('quest_sequence.empty_title', fallback: 'No rounds available right now.'),
            textAlign: TextAlign.center,
            softWrap: true,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
          ),
          const SizedBox(height: 14),
          VowlBentoButton(
            label: context.tr('common.back', fallback: 'Back'),
            backgroundColor: accent,
            onTap: onBack,
          ),
        ],
      ),
    );
  }
}

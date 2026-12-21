import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';

/// Clean Swiss Bento game row inside Mastery Duel Hub.
class MasteryDuelGameCard extends StatelessWidget {
  final MasteryDuelGameStatus status;
  final VoidCallback onTap;

  const MasteryDuelGameCard({
    super.key,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final gameTheme = LevelThemeHelper.getTheme(status.gameType.name, isDark: isDark);
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return VowlBentoCard(
      onTap: onTap,
      borderRadius: 16,
      borderColor: status.hasCrown ? goldAccent.withValues(alpha: 0.55) : tokens.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      semanticsLabel: status.isUnlocked
          ? '${gameTheme.title}, ${status.completedLevels.length} completed'
          : '${gameTheme.title}, locked. Complete Level 1 to unlock',
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: status.isUnlocked
                  ? gameTheme.primaryColor.withValues(alpha: 0.14)
                  : tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              status.isUnlocked ? gameTheme.icon : LucideIcons.lock,
              color: status.isUnlocked ? gameTheme.primaryColor : tokens.textDisabled,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      gameTheme.title,
                      softWrap: true,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: status.isUnlocked ? tokens.textPrimary : tokens.textSecondary,
                      ),
                    ),
                    if (status.hasCrown) Icon(LucideIcons.award, size: 14, color: goldAccent),
                  ],
                ),
                const SizedBox(height: 4),
                if (status.isUnlocked)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          context.tr(
                            'mastery_duel.game_done_pill',
                            args: ['${status.completedLevels.length}'],
                            fallback: '${status.completedLevels.length} done',
                          ),
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: gameTheme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status.bestScore > 0
                              ? context.tr(
                                  'mastery_duel.best_score_pill',
                                  args: ['${status.bestScore}'],
                                  fallback: 'Best: ${status.bestScore} pts',
                                )
                              : context.tr('mastery_duel.ready_to_play', fallback: 'Ready to play'),
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: gameTheme.primaryColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    context.tr('mastery_duel.complete_l1_unlock', fallback: 'Complete Level 1 to unlock'),
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: status.isUnlocked ? gameTheme.primaryColor : tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              border: status.isUnlocked ? null : Border.all(color: tokens.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  status.isUnlocked ? Icons.play_arrow_rounded : LucideIcons.lock,
                  size: 14,
                  color: status.isUnlocked ? Colors.white : tokens.textSecondary,
                ),
                const SizedBox(width: 3),
                Text(
                  status.isUnlocked
                      ? context.tr('mastery_duel.play_btn', fallback: 'Play')
                      : context.tr('mastery_duel.unlock_pill', fallback: 'Unlock'),
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: status.isUnlocked ? Colors.white : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

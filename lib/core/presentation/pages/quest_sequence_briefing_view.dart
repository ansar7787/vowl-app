import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Connected vertical Clean Swiss Bento step rail rendered inside
/// [QuestSequencePage] while rounds remain.
class QuestSequenceBriefingView extends StatelessWidget {
  final List<GameQuest> quests;
  final int currentIndex;
  final Color accentColor;
  final bool isLaunching;
  final VoidCallback onStartNext;
  final ValueChanged<GameQuest> onReplayStep;

  const QuestSequenceBriefingView({
    super.key,
    required this.quests,
    required this.currentIndex,
    required this.accentColor,
    required this.isLaunching,
    required this.onStartNext,
    required this.onReplayStep,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < quests.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final quest = quests[i];
              final isDone = i < currentIndex;
              final isCurrent = i == currentIndex;
              final subtype = quest.subtype;
              final title = subtype != null
                  ? GameHelper.getGameMetadata(subtype, isDark: isDark).title
                  : GameHelper.toDisplayTitleCase(quest.type?.name ?? 'Quest');
              final catAccent = subtype != null
                  ? CategoryColors.accessibleAccent(
                      CategoryColors.forCategory(subtype.category.name),
                      isDark: isDark,
                    )
                  : accentColor;

              return VowlBentoCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(14),
                borderColor: isCurrent
                    ? accentColor
                    : (isDone ? emeraldAccent : tokens.border),
                borderWidth: isCurrent ? 1.5 : 1.0,
                onTap: isLaunching
                    ? null
                    : () {
                        if (isCurrent) {
                          onStartNext();
                        } else if (isDone) {
                          onReplayStep(quest);
                        }
                      },
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDone
                            ? emeraldAccent
                            : (isCurrent
                                  ? accentColor
                                  : tokens.bentoCompartment),
                        borderRadius: BorderRadius.circular(10),
                        border: (isDone || isCurrent)
                            ? null
                            : Border.all(color: tokens.border, width: 1.0),
                      ),
                      alignment: Alignment.center,
                      child: isDone
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Colors.white,
                            )
                          : Text(
                              '${i + 1}',
                              style: textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: isCurrent
                                    ? Colors.white
                                    : tokens.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            softWrap: true,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr(
                              'quest_archive.level',
                              args: [quest.difficulty.toString()],
                              fallback: 'Lv.${quest.difficulty}',
                            ),
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: catAccent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Text(
                        isDone
                            ? context.tr('quest_sequence.replay', fallback: 'Replay')
                            : (isCurrent
                                  ? context.tr(
                                      'quest_sequence.up_next',
                                      fallback: 'Next',
                                    )
                                  : context.tr(
                                      'quest_sequence.locked',
                                      fallback: 'Queued',
                                    )),
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: isDone
                              ? emeraldAccent
                              : (isCurrent ? accentColor : tokens.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

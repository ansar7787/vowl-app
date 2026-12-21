import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_body.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_gate.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_translate.dart';

/// Edge-to-edge Leitner Word Bank due review footer bar for `HomePowerWordCard`.
class PowerWordLeitnerBar extends StatelessWidget {
  final int dueCount;
  final Color amberInk;

  const PowerWordLeitnerBar({
    super.key,
    required this.dueCount,
    required this.amberInk,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      onTap: () => context.push('${AppRouter.wordBankRoute}?filter=practice'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: amberInk,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                dueCount == 1
                    ? context.tr(
                        'home.leitner_due_one',
                        fallback: '1 word due for review — Practice ›',
                      )
                    : context.tr(
                        'home.leitner_due_bar',
                        args: [dueCount.toString()],
                        fallback: '$dueCount words due for review — Practice ›',
                      ),
                softWrap: true,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: amberInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Body slot switching cleanly between loading placeholder, completion status,
/// progressive ad/premium unlock gate, and the active [PowerWordFullBody].
class PowerWordContentSlot extends StatelessWidget {
  final bool isLoading, showDoneState, isAdGateBlocked, isUnlockingAd, isNextBlockedByAd, solved, revealed, hasNextWord;
  final int unlockedCap, doneCount, totalCount;
  final DailyWordSet? wordSet;
  final DailyWord? activeWord;
  final Set<String> solvedIds;
  final Set<String> wrongOptions;
  final PowerWordTranslationUiState translationState;
  final Color indigoInk, emeraldInk, amberInk;
  final VoidCallback onOpenDailyWords, onSpeakClue, onSpeakNormal, onSpeakSlow, onToggleTranslate, onSpeakTranslated, onReveal, onNextWord, onWatchAd, onGoPremium;
  final ValueChanged<String> onChoiceTap;

  const PowerWordContentSlot({
    super.key,
    required this.isLoading,
    required this.showDoneState,
    required this.isAdGateBlocked,
    required this.isUnlockingAd,
    required this.isNextBlockedByAd,
    required this.unlockedCap,
    required this.wordSet,
    required this.activeWord,
    required this.solved,
    required this.revealed,
    required this.hasNextWord,
    required this.doneCount,
    required this.totalCount,
    this.solvedIds = const {},
    required this.wrongOptions,
    this.translationState = const PowerWordTranslationUiState(),
    required this.indigoInk,
    required this.emeraldInk,
    required this.amberInk,
    required this.onOpenDailyWords,
    required this.onSpeakClue,
    required this.onSpeakNormal,
    required this.onSpeakSlow,
    required this.onToggleTranslate,
    required this.onSpeakTranslated,
    required this.onChoiceTap,
    required this.onReveal,
    required this.onNextWord,
    required this.onWatchAd,
    required this.onGoPremium,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (isLoading && wordSet == null) {
      return Container(
        height: 52,
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }
    if (showDoneState || wordSet == null || activeWord == null) {
      return PowerWordStatusRow(
        title: showDoneState
            ? context.tr(
                'home.power_word_all_done',
                fallback: "Today's words mastered",
              )
            : context.tr(
                'home.power_word_fallback_title',
                fallback: 'Daily 10 Words Ready',
              ),
        linkLabel: showDoneState
            ? context.tr('home.power_word_review_cta', fallback: 'Practice Deck ›')
            : context.tr('home.power_word_open_cta', fallback: 'Open Words ›'),
        linkColor: showDoneState ? emeraldInk : indigoInk,
        doneIconColor: showDoneState ? emeraldInk : null,
        showRewardPills: showDoneState,
        indigoInk: indigoInk,
        emeraldInk: emeraldInk,
        onOpenDailyWords: onOpenDailyWords,
      );
    }
    if (isAdGateBlocked) {
      return PowerWordAdGateCard(
        doneCount: doneCount,
        totalCount: totalCount,
        unlockedCap: unlockedCap,
        isUnlockingAd: isUnlockingAd,
        indigoInk: indigoInk,
        amberInk: amberInk,
        onWatchAd: onWatchAd,
        onGoPremium: onGoPremium,
      );
    }
    return PowerWordFullBody(
      word: activeWord!,
      wordSet: wordSet!,
      solvedIds: solvedIds,
      solved: solved,
      revealed: revealed,
      hasNextWord: hasNextWord,
      isNextBlockedByAd: isNextBlockedByAd,
      unlockedCap: unlockedCap,
      doneCount: doneCount,
      totalCount: totalCount,
      wrongOptions: wrongOptions,
      translationState: translationState,
      indigoInk: indigoInk,
      emeraldInk: emeraldInk,
      amberInk: amberInk,
      onOpenDailyWords: onOpenDailyWords,
      onSpeakClue: onSpeakClue,
      onSpeakNormal: onSpeakNormal,
      onSpeakSlow: onSpeakSlow,
      onToggleTranslate: onToggleTranslate,
      onSpeakTranslated: onSpeakTranslated,
      onChoiceTap: onChoiceTap,
      onReveal: onReveal,
      onNextWord: onNextWord,
    );
  }
}

/// Completed or fallback summary row inside `HomePowerWordCard`.
class PowerWordStatusRow extends StatelessWidget {
  final String title;
  final String linkLabel;
  final Color linkColor;
  final Color? doneIconColor;
  final bool showRewardPills;
  final Color indigoInk;
  final Color emeraldInk;
  final VoidCallback onOpenDailyWords;

  const PowerWordStatusRow({
    super.key,
    required this.title,
    required this.linkLabel,
    required this.linkColor,
    this.doneIconColor,
    this.showRewardPills = false,
    required this.indigoInk,
    required this.emeraldInk,
    required this.onOpenDailyWords,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (doneIconColor != null) ...[
                  Icon(Icons.check_circle_rounded, size: 16, color: doneIconColor),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    title,
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: onOpenDailyWords,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  linkLabel,
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: linkColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showRewardPills) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr('home.power_word_bonus_earned', fallback: 'Session Bonus'),
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              PowerWordRewardPills(indigoInk: indigoInk, emeraldInk: emeraldInk),
            ],
          ),
        ],
      ],
    );
  }
}

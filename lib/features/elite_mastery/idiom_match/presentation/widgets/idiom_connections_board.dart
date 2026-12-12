import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_practice_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_connections_feedback.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Step 1 of Practice: Match 3 situations to 3 idioms (+1 decoy)
/// with collapse-on-match and clear trap feedback.
class IdiomConnectionsBoard extends StatelessWidget {
  final IdiomPracticeBoard board;
  final List<int> situationOrder;
  final List<IdiomChoiceItem> idiomChoices;
  final int? selectedSituationIdx;
  final int? selectedChoiceIdx;
  final Set<int> matchedPairIndices;
  final String? feedbackText;
  final bool lastFeedbackWasMatch;
  final int shakeCount;
  final int boardMistakes;
  final Set<int> trippedPairIndices;
  final bool showHint;
  final ValueChanged<int> onSelectSituation;
  final ValueChanged<int> onSelectChoice;
  final ValueChanged<int> onReviewMatchedPair;

  const IdiomConnectionsBoard({
    super.key,
    required this.board,
    required this.situationOrder,
    required this.idiomChoices,
    required this.selectedSituationIdx,
    required this.selectedChoiceIdx,
    required this.matchedPairIndices,
    required this.feedbackText,
    required this.lastFeedbackWasMatch,
    required this.shakeCount,
    this.boardMistakes = 0,
    this.trippedPairIndices = const {},
    required this.showHint,
    required this.onSelectSituation,
    required this.onSelectChoice,
    required this.onReviewMatchedPair,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    final unmatchedSituations = situationOrder
        .where((idx) => !matchedPairIndices.contains(idx))
        .toList();
    final remainingChoices = <({int choiceIdx, IdiomChoiceItem item})>[];
    for (int i = 0; i < idiomChoices.length; i++) {
      final ch = idiomChoices[i];
      if (ch.pairIndex < 0 || !matchedPairIndices.contains(ch.pairIndex)) {
        remainingChoices.add((choiceIdx: i, item: ch));
      }
    }
    final allDone = matchedPairIndices.length >= board.pairs.length;

    // Optional visual hint spotlight on the first unmatched situation.
    final int? hintedPairIdx =
        showHint && !allDone && unmatchedSituations.isNotEmpty
        ? unmatchedSituations.first
        : null;

    return ShakeableWrapper(
      shakeCount: shakeCount,
      duration: const Duration(milliseconds: 220),
      offset: 4.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: IdiomSurfaceStyle.flatCard(
              context,
              borderColor: (allDone ? AppColors.emerald500 : catAccent)
                  .withValues(alpha: 0.45),
              radius: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _PillBadge(
                      label: allDone
                          ? context.tr(
                              'games.idiom_match_board_cleared',
                              fallback: 'All pairs matched',
                            )
                          : (selectedSituationIdx != null
                                ? 'Now pick its matching idiom'
                                : (selectedChoiceIdx != null
                                      ? 'Now pick its matching situation'
                                      : 'Match each situation (${matchedPairIndices.length}/${board.pairs.length})')),
                      bgColor: (allDone ? AppColors.emerald500 : catAccent)
                          .withValues(alpha: 0.14),
                      textColor: allDone ? emeraldInk : catTextInk,
                    ),
                    _PillBadge(
                      label: '${board.cefr} • ${board.boardTitle}',
                      bgColor: dark ? AppColors.slate800 : AppColors.slate100,
                      textColor: mutedInk,
                    ),
                    if (allDone && boardMistakes == 0)
                      _PillBadge(
                        key: const Key('practice_clean_sweep_badge'),
                        label: context.tr(
                          'games.idiom_match_clean_sweep',
                          fallback: 'No mistakes',
                        ),
                        bgColor: AppColors.emerald500.withValues(alpha: 0.14),
                        textColor: emeraldInk,
                      ),
                  ],
                ),
                if (matchedPairIndices.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  IdiomMatchedChipsRow(
                    board: board,
                    matchedPairIndices: matchedPairIndices,
                    trippedPairIndices: trippedPairIndices,
                    onReviewMatchedPair: onReviewMatchedPair,
                  ),
                ],
              ],
            ),
          ),
          if (!allDone) ...[
            SizedBox(height: 12.h),
            Text(
              '1. Pick a situation',
              softWrap: true,
              style: IdiomSurfaceStyle.eyebrowStyle(mutedInk),
            ),
            SizedBox(height: 6.h),
            for (final sIdx in unmatchedSituations) ...[
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: AnimatedContainer(
                  duration: VowlMotion.shouldReduceMotion(context)
                      ? Duration.zero
                      : VowlMotion.fast,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: selectedSituationIdx == sIdx
                        ? catAccent.withValues(alpha: dark ? 0.18 : 0.1)
                        : IdiomSurfaceStyle.cardBg(context),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: selectedSituationIdx == sIdx
                          ? catAccent
                          : (hintedPairIdx == sIdx
                                ? catAccent.withValues(alpha: 0.75)
                                : (dark
                                      ? AppColors.slate700
                                      : AppColors.slate200)),
                      width:
                          selectedSituationIdx == sIdx || hintedPairIdx == sIdx
                          ? 1.6
                          : 1.1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        button: true,
                        selected: selectedSituationIdx == sIdx,
                        label: 'Situation: ${board.pairs[sIdx].situation}',
                        child: ScaleButton(
                          key: Key('practice_situation_$sIdx'),
                          debounceDuration: const Duration(milliseconds: 180),
                          onTap: () => onSelectSituation(sIdx),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(
                              padding: EdgeInsets.all(14.r),
                              child: Text(
                                board.pairs[sIdx].situation,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.5.sp,
                                  fontWeight: selectedSituationIdx == sIdx
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: primaryInk,
                                  height: 1.42,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (selectedSituationIdx == sIdx)
                        Padding(
                          padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
                          child: IdiomSurfaceStyle.translateBar(
                            context,
                            buttonKey: const Key(
                              'practice_situation_translate_button',
                            ),
                            toggleKey: const Key(
                              'practice_situation_translate_toggle',
                            ),
                            text: board.pairs[sIdx].situation,
                            accentColor: catTextInk,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            SizedBox(height: 8.h),
            Text(
              '2. Pick its matching idiom (1 decoy)',
              softWrap: true,
              style: IdiomSurfaceStyle.eyebrowStyle(mutedInk),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                for (final entry in remainingChoices)
                  Semantics(
                    button: true,
                    selected: selectedChoiceIdx == entry.choiceIdx,
                    label: 'Idiom: ${entry.item.idiom}',
                    child: ScaleButton(
                      key: Key('practice_idiom_choice_${entry.choiceIdx}'),
                      debounceDuration: const Duration(milliseconds: 180),
                      onTap: () => onSelectChoice(entry.choiceIdx),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 11.h,
                          ),
                          decoration: BoxDecoration(
                            color: selectedChoiceIdx == entry.choiceIdx
                                ? catAccent.withValues(alpha: dark ? 0.2 : 0.12)
                                : ElitePhaseHelper.subCardColor(context),
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: selectedChoiceIdx == entry.choiceIdx
                                  ? catAccent
                                  : (hintedPairIdx != null &&
                                            entry.item.pairIndex ==
                                                hintedPairIdx
                                        ? catAccent.withValues(alpha: 0.75)
                                        : ElitePhaseHelper.subCardBorderColor(
                                            context,
                                          )),
                              width: selectedChoiceIdx == entry.choiceIdx
                                  ? 1.6
                                  : 1.2,
                            ),
                          ),
                          child: Text(
                            entry.item.idiom,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.5.sp,
                              fontWeight: FontWeight.w600,
                              color: primaryInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (feedbackText != null && feedbackText!.trim().isNotEmpty) ...[
            SizedBox(height: 12.h),
            IdiomConnectionsFeedback(
              feedbackText: feedbackText!,
              isMatch: lastFeedbackWasMatch,
            ),
          ],
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _PillBadge({
    super.key,
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        label,
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

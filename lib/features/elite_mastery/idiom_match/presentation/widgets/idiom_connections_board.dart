import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_practice_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_connections_feedback.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Step 1 of Practice: Face-Up Connections Clear board matching 3 situations
/// to 3 idioms (+1 decoy) with collapse-on-match and trap-specific feedback.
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
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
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
            decoration: ElitePhaseHelper.cardDecoration(
              context,
              borderAccent: allDone ? AppColors.emerald500 : AppColors.amber500,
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
                              fallback: 'BOARD CLEARED',
                            )
                          : (selectedSituationIdx != null
                                ? 'NOW PICK THE MATCHING IDIOM'
                                : (selectedChoiceIdx != null
                                      ? 'NOW PICK THE MATCHING SITUATION'
                                      : 'PAIR SITUATION + IDIOM (${matchedPairIndices.length}/${board.pairs.length})')),
                      color: allDone
                          ? AppColors.emerald500
                          : (selectedSituationIdx != null ||
                                    selectedChoiceIdx != null
                                ? AppColors.indigo500
                                : AppColors.amber500),
                      textColor: allDone
                          ? emeraldInk
                          : (selectedSituationIdx != null ||
                                    selectedChoiceIdx != null
                                ? indigoInk
                                : amberInk),
                    ),
                    _PillBadge(
                      label: '${board.cefr} • ${board.boardTitle}',
                      color: AppColors.indigo500,
                      textColor: indigoInk,
                    ),
                    if (allDone && boardMistakes == 0)
                      _PillBadge(
                        key: const Key('practice_clean_sweep_badge'),
                        label: context.tr(
                          'games.idiom_match_clean_sweep',
                          fallback: 'CLEAN SWEEP',
                        ),
                        color: AppColors.emerald500,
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
              '1. TAP A SITUATION',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                color: mutedInk,
                letterSpacing: 0.6,
              ),
            ),
            SizedBox(height: 6.h),
            for (final sIdx in unmatchedSituations) ...[
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Semantics(
                  button: true,
                  selected: selectedSituationIdx == sIdx,
                  label: 'Situation: ${board.pairs[sIdx].situation}',
                  child: ScaleButton(
                    key: Key('practice_situation_$sIdx'),
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: () => onSelectSituation(sIdx),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: AnimatedContainer(
                        duration: VowlMotion.shouldReduceMotion(context)
                            ? Duration.zero
                            : VowlMotion.fast,
                        width: double.infinity,
                        padding: EdgeInsets.all(14.r),
                        decoration: BoxDecoration(
                          color: selectedSituationIdx == sIdx
                              ? AppColors.indigo500.withValues(
                                  alpha: dark ? 0.22 : 0.1,
                                )
                              : (dark ? AppColors.slate900 : Colors.white),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: selectedSituationIdx == sIdx
                                ? AppColors.indigo500
                                : (hintedPairIdx == sIdx
                                      ? AppColors.amber500
                                      : (dark
                                            ? AppColors.slate700
                                            : AppColors.slate200)),
                            width:
                                selectedSituationIdx == sIdx ||
                                    hintedPairIdx == sIdx
                                ? 1.8
                                : 1.0,
                          ),
                        ),
                        child: Text(
                          board.pairs[sIdx].situation,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: selectedSituationIdx == sIdx
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: primaryInk,
                            height: 1.38,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(height: 8.h),
            Text(
              '2. TAP ITS MATCHING IDIOM (1 DECOY HIDING)',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                color: mutedInk,
                letterSpacing: 0.6,
              ),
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
                                ? AppColors.amber500.withValues(
                                    alpha: dark ? 0.22 : 0.14,
                                  )
                                : ElitePhaseHelper.subCardColor(context),
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(
                              color: selectedChoiceIdx == entry.choiceIdx
                                  ? AppColors.amber500
                                  : (hintedPairIdx != null &&
                                            entry.item.pairIndex ==
                                                hintedPairIdx
                                        ? AppColors.amber500
                                        : ElitePhaseHelper.subCardBorderColor(
                                            context,
                                          )),
                              width: selectedChoiceIdx == entry.choiceIdx
                                  ? 1.8
                                  : 1.2,
                            ),
                          ),
                          child: Text(
                            entry.item.idiom,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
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
  final Color color;
  final Color textColor;

  const _PillBadge({
    super.key,
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

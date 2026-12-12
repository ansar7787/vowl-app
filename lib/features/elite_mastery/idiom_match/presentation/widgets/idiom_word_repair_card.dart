import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_practice_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Step 2 of Practice: Tap the 1 wrong word inside a realistic sentence
/// to fix the idiom and unlock the scaffold CTA.
class IdiomWordRepairCard extends StatelessWidget {
  final IdiomPracticeBoard board;
  final bool isSolved;
  final String? feedbackText;
  final int shakeCount;
  final ValueChanged<int> onTapWord;
  final VoidCallback onSpeakRepaired;

  const IdiomWordRepairCard({
    super.key,
    required this.board,
    required this.isSolved,
    required this.feedbackText,
    required this.shakeCount,
    required this.onTapWord,
    required this.onSpeakRepaired,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );

    return ShakeableWrapper(
      shakeCount: shakeCount,
      duration: const Duration(milliseconds: 220),
      offset: 4.0,
      child: Container(
        key: const Key('idiom_word_repair_card'),
        padding: EdgeInsets.all(16.r),
        decoration: IdiomSurfaceStyle.flatCard(
          context,
          borderColor: (isSolved ? AppColors.emerald500 : catAccent).withValues(
            alpha: 0.42,
          ),
          radius: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  isSolved ? Icons.verified_rounded : Icons.build_rounded,
                  size: 18.sp,
                  color: isSolved ? emeraldInk : catTextInk,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    isSolved
                        ? context.tr(
                            'games.idiom_match_idiom_repaired',
                            fallback: 'Fixed!',
                          )
                        : context.tr(
                            'games.idiom_match_tap_broken_word',
                            fallback: 'Tap the word that sounds wrong',
                          ),
                    softWrap: true,
                    style: IdiomSurfaceStyle.eyebrowStyle(
                      isSolved ? emeraldInk : catTextInk,
                    ),
                  ),
                ),
                if (isSolved)
                  Semantics(
                    button: true,
                    label: 'Listen to repaired sentence',
                    child: IconButton(
                      key: const Key('practice_repair_audio_button'),
                      onPressed: onSpeakRepaired,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        Icons.volume_up_rounded,
                        size: 20.sp,
                        color: emeraldInk,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 8.h,
              children: List.generate(board.repairSentenceWords.length, (i) {
                final isTarget = i == board.brokenWordIndex;
                final wordText = isSolved && isTarget
                    ? board.fixedWord
                    : board.repairSentenceWords[i];
                return Semantics(
                  button: true,
                  enabled: !isSolved,
                  label: isSolved && isTarget
                      ? 'Fixed word: ${board.fixedWord}'
                      : 'Word: ${board.repairSentenceWords[i]}',
                  child: ScaleButton(
                    key: Key('practice_repair_word_$i'),
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: isSolved ? null : () => onTapWord(i),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 11.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSolved && isTarget
                              ? AppColors.emerald500.withValues(
                                  alpha: dark ? 0.18 : 0.1,
                                )
                              : ElitePhaseHelper.subCardColor(context),
                          borderRadius: BorderRadius.circular(11.r),
                          border: Border.all(
                            color: isSolved && isTarget
                                ? AppColors.emerald500
                                : ElitePhaseHelper.subCardBorderColor(context),
                            width: isSolved && isTarget ? 1.6 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSolved && isTarget) ...[
                              Text(
                                board.repairSentenceWords[i],
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.5.sp,
                                  color: roseInk,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              SizedBox(width: 6.w),
                            ],
                            Text(
                              wordText,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.5.sp,
                                fontWeight: isSolved && isTarget
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSolved && isTarget
                                    ? emeraldInk
                                    : primaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            if (!isSolved)
              IdiomSurfaceStyle.translateBar(
                context,
                buttonKey: const Key(
                  'practice_repair_sentence_translate_button',
                ),
                toggleKey: const Key(
                  'practice_repair_sentence_translate_toggle',
                ),
                text: board.repairSentenceWords.join(' '),
                accentColor: catTextInk,
              ),
            if (feedbackText != null && feedbackText!.trim().isNotEmpty) ...[
              SizedBox(height: 12.h),
              Semantics(
                liveRegion: true,
                child: Container(
                  key: const Key('practice_repair_feedback'),
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: (isSolved ? AppColors.emerald500 : AppColors.rose500)
                        .withValues(alpha: dark ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feedbackText!,
                        softWrap: true,
                        style: IdiomSurfaceStyle.bodyStyle(primaryInk),
                      ),
                      IdiomSurfaceStyle.translateBar(
                        context,
                        buttonKey: const Key(
                          'practice_repair_translate_button',
                        ),
                        toggleKey: const Key(
                          'practice_repair_translate_toggle',
                        ),
                        text: isSolved
                            ? '${board.repairedSentence} — $feedbackText'
                            : feedbackText!,
                        accentColor: isSolved ? emeraldInk : roseInk,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_glue_lab_parts.dart';

/// Interactive "Two-Word Glue Lab" card for the Collocations Learn phase.
class CollocationGlueLabCard extends StatelessWidget {
  final CollocationLearnItem item;
  final String? testedWord;
  final int naturalnessScore;
  final String? feedbackMessage;
  final bool? lastTestNatural;
  final List<String> alternativePairs;
  final bool isUnlocked;
  final Set<String> testedWords;
  final int shakeCount;
  final bool showLockedNudge;
  final Color primaryColor;
  final ValueChanged<CollocationNaturalnessTest> onTestCandidate;
  final ValueChanged<String>? onSpeakAlternative;

  const CollocationGlueLabCard({
    super.key,
    required this.item,
    required this.testedWord,
    required this.naturalnessScore,
    required this.feedbackMessage,
    required this.lastTestNatural,
    this.alternativePairs = const [],
    required this.isUnlocked,
    required this.testedWords,
    required this.shakeCount,
    required this.showLockedNudge,
    required this.primaryColor,
    required this.onTestCandidate,
    this.onSpeakAlternative,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final slotColor = lastTestNatural == true
        ? AppColors.emerald500
        : (lastTestNatural == false ? AppColors.rose500 : primaryColor);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: (isUnlocked ? AppColors.emerald500 : primaryColor).withValues(
            alpha: 0.35,
          ),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        '${item.topicEmoji} ${item.sceneLabel}',
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : AppColors.slate100,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        item.cefr,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        context.tr(
                          'collocations_ui.register_${item.register.toLowerCase()}',
                          fallback: item.register,
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.emerald400
                              : AppColors.emerald600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              TtsSpeakerButtonWidget(
                text: isUnlocked ? item.textToSpeak : item.pair,
                color: isUnlocked ? AppColors.emerald500 : primaryColor,
                size: 40.r,
              ),
            ],
          ),
          SizedBox(height: 14.h),
          CollocationSentenceSlotPreview(
            sentenceWithSlot: item.sentenceWithSlot,
            testedWord: testedWord,
            slotColor: slotColor,
            isDark: isDark,
          ),
          if (isUnlocked) ...[
            SizedBox(height: 10.h),
            CollocationUnlockedBondPill(
              pair: item.pair,
              isDark: isDark,
              reduceMotion: reduceMotion,
            ),
          ],
          SizedBox(height: 14.h),
          CollocationNaturalnessGauge(
            score: naturalnessScore,
            lastTestNatural: lastTestNatural,
            primaryColor: primaryColor,
            isDark: isDark,
            reduceMotion: reduceMotion,
          ),
          SizedBox(height: 16.h),
          Text(
            context.tr(
              'collocations_ui.tap_word_to_test',
              fallback: 'TAP A WORD TO TEST HOW NATURAL IT SOUNDS',
            ),
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: isDark ? AppColors.slate400 : AppColors.slate500,
            ),
          ),
          SizedBox(height: 10.h),
          ShakeableWrapper(
            shakeCount: shakeCount,
            offset: 4,
            duration: const Duration(milliseconds: 280),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Wrap(
                  spacing: 10.w,
                  runSpacing: 10.h,
                  alignment: WrapAlignment.center,
                  children: item.naturalnessTests.map((candidate) {
                    final isCurrent = testedWord == candidate.word;
                    final wasTested = testedWords.contains(candidate.word);
                    final isNaturalPick = isCurrent && candidate.isNatural;
                    final isClunkyPick =
                        (isCurrent && !candidate.isNatural) ||
                        (wasTested && !candidate.isNatural);

                    final bg = isNaturalPick
                        ? AppColors.emerald500.withValues(alpha: 0.16)
                        : isClunkyPick
                        ? AppColors.rose500.withValues(alpha: 0.12)
                        : (isDark ? AppColors.slate800 : AppColors.slate100);
                    final border = isNaturalPick
                        ? AppColors.emerald500
                        : isClunkyPick
                        ? AppColors.rose500.withValues(alpha: 0.7)
                        : (isDark ? AppColors.slate700 : AppColors.slate300);
                    final textColor = isNaturalPick
                        ? AppColors.emerald500
                        : isClunkyPick
                        ? AppColors.rose500
                        : (isDark ? Colors.white : AppColors.slate900);

                    return ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: 88.w,
                        maxWidth: constraints.maxWidth,
                      ),
                      child: Semantics(
                        button: true,
                        label: 'Test word ${candidate.word}',
                        child: ScaleButton(
                          debounceDuration: const Duration(milliseconds: 120),
                          onTap: () => onTestCandidate(candidate),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            constraints: BoxConstraints(minHeight: 48.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 12.h,
                            ),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(
                                color: border,
                                width: isCurrent ? 2.0 : 1.5,
                              ),
                              boxShadow: isCurrent
                                  ? const []
                                  : [
                                      BoxShadow(
                                        color: border.withValues(alpha: 0.45),
                                        offset: const Offset(0, 3),
                                        blurRadius: 0,
                                      ),
                                    ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isNaturalPick) ...[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.emerald500,
                                    size: 16.r,
                                  ),
                                  SizedBox(width: 6.w),
                                ] else if (isClunkyPick) ...[
                                  Icon(
                                    Icons.close_rounded,
                                    color: AppColors.rose500,
                                    size: 16.r,
                                  ),
                                  SizedBox(width: 6.w),
                                ],
                                Flexible(
                                  child: Text(
                                    candidate.word,
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 15.sp,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          if (feedbackMessage != null || showLockedNudge) ...[
            SizedBox(height: 14.h),
            CollocationFeedbackCallout(
              message: showLockedNudge
                  ? context.tr(
                      'collocations_ui.locked_nudge',
                      fallback:
                          'Test the word keys above to lock the 100% natural match first!',
                    )
                  : feedbackMessage!,
              isPositive: lastTestNatural == true && !showLockedNudge,
              isDark: isDark,
              reduceMotion: reduceMotion,
              testedWord: showLockedNudge ? null : testedWord,
              alternativePairs: showLockedNudge ? const [] : alternativePairs,
              onSpeakAlternative: onSpeakAlternative,
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_chrome.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Practice Phase Drill 1: "Idiom Reel Lock" — inline cyclable word reels.
class IdiomsPracticeTumblerCard extends StatelessWidget {
  final PreparedIdiomDrill drill;
  final int index;
  final int totalCount;
  final List<int> reelPositions;
  final bool hasChecked;
  final bool isCorrect;
  final String? feedbackText;
  final bool showHint;
  final int missCount;
  final int shakeCount;
  final Color primaryColor;
  final bool isRetryRound;
  final int retryCount;
  final ScrollController? scrollController;
  final void Function(int reelIndex, int delta) onCycleReel;
  final ValueChanged<String>? onSpeak;
  final VoidCallback onRevealAnswer;

  const IdiomsPracticeTumblerCard({
    super.key,
    required this.drill,
    required this.index,
    required this.totalCount,
    required this.reelPositions,
    required this.hasChecked,
    required this.isCorrect,
    required this.feedbackText,
    required this.showHint,
    required this.missCount,
    required this.shakeCount,
    required this.primaryColor,
    this.isRetryRound = false,
    this.retryCount = 0,
    this.scrollController,
    required this.onCycleReel,
    this.onSpeak,
    required this.onRevealAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final src = drill.source;

    return VocabularyScrollbar(
      controller: scrollController,
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          IdiomsPracticeHeader(
            index: index,
            totalCount: totalCount,
            modeTag: 'Exact phrase',
            cefr: src.cefr,
            primaryColor: primaryColor,
            isRetryRound: isRetryRound,
            retryCount: retryCount,
          ),
          SizedBox(height: 12.h),
          if (showHint && src.hint.isNotEmpty) ...[
            IdiomsPracticeHintBanner(hint: src.hint),
            SizedBox(height: 12.h),
          ],
          ShakeableWrapper(
            shakeCount: shakeCount,
            duration: const Duration(milliseconds: 220),
            offset: 4.0,
            child: Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate900 : Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: hasChecked
                      ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                      : (isDark ? AppColors.slate800 : AppColors.slate200),
                  width: hasChecked ? 1.5 : 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    src.question,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  _buildLiveSentencePreview(isDark),
                  SizedBox(height: 8.h),
                  IdiomsTranslateBar(
                    originalText: (hasChecked && isCorrect)
                        ? '${src.sentencePrefix} ${src.word.toLowerCase()} ${src.sentenceSuffix}'
                              .trim()
                        : src.question,
                    accentColor: primaryColor,
                    label: context.tr(
                      'idioms_game.translate_prompt',
                      fallback: 'Translate',
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'Use the arrows to pick the exact words:',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  ...List.generate(drill.reels.length, (rIdx) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: _buildReelControl(
                        reelIndex: rIdx,
                        isDark: isDark,
                        reduceMotion: reduceMotion,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          if (hasChecked && feedbackText != null) ...[
            SizedBox(height: 14.h),
            IdiomsPracticeFeedbackBanner(
              isCorrect: isCorrect,
              message: feedbackText!,
            ),
          ],
          if (missCount >= 2 && !(hasChecked && isCorrect)) ...[
            SizedBox(height: 10.h),
            IdiomsPracticeRevealButton(onRevealAnswer: onRevealAnswer),
          ],
          SizedBox(height: 20.h),
        ],
      ),
      ),
    );
  }

  Widget _buildLiveSentencePreview(bool isDark) {
    final src = drill.source;
    final selectedWords = <String>[];
    for (var i = 0; i < drill.reels.length; i++) {
      final choices = drill.reels[i].choices;
      final pos = i < reelPositions.length ? reelPositions[i] : 0;
      if (choices.isNotEmpty) {
        selectedWords.add(choices[pos % choices.length]);
      }
    }

    final connector = src.connectorWords.isNotEmpty
        ? ' ${src.connectorWords.join(' ')} '
        : ' ';
    final phrase = selectedWords.join(connector).trim();
    final suffixText = src.sentenceSuffix.isEmpty
        ? ''
        : (src.sentenceSuffix.startsWith('.') ||
                  src.sentenceSuffix.startsWith('!') ||
                  src.sentenceSuffix.startsWith(',') ||
                  src.sentenceSuffix.startsWith('?')
              ? src.sentenceSuffix
              : ' ${src.sentenceSuffix}');
    final fullSentence = [
      if (src.sentencePrefix.isNotEmpty) src.sentencePrefix,
      '$phrase$suffixText',
    ].join(' ').trim();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate950 : AppColors.slate50,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  color: isDark ? AppColors.slate200 : AppColors.slate800,
                ),
                children: [
                  if (src.sentencePrefix.isNotEmpty)
                    TextSpan(text: '${src.sentencePrefix} '),
                  TextSpan(
                    text: phrase,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: hasChecked
                          ? (isCorrect
                                ? AppColors.emerald500
                                : AppColors.rose500)
                          : primaryColor,
                      decoration: TextDecoration.underline,
                      decorationThickness: 2,
                    ),
                  ),
                  if (suffixText.isNotEmpty) TextSpan(text: suffixText),
                ],
              ),
            ),
          ),
          if (onSpeak != null) ...[
            SizedBox(width: 8.w),
            ScaleButton(
              onTap: () => onSpeak!(fullSentence),
              child: Container(
                constraints: BoxConstraints(minWidth: 40.r, minHeight: 40.r),
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.volume_up_rounded,
                  size: 18.r,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReelControl({
    required int reelIndex,
    required bool isDark,
    required bool reduceMotion,
  }) {
    final choices = drill.reels[reelIndex].choices;
    final pos = reelIndex < reelPositions.length ? reelPositions[reelIndex] : 0;
    final safePos = choices.isEmpty ? 0 : pos % choices.length;
    final currentWord = choices.isNotEmpty ? choices[safePos] : '';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate950 : AppColors.slate50,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ScaleButton(
            onTap: () => onCycleReel(reelIndex, -1),
            child: Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.chevron_left_rounded,
                color: primaryColor,
                size: 26.r,
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: reduceMotion ? Duration.zero : VowlMotion.fast,
                  child: Text(
                    currentWord,
                    key: ValueKey('reel_${reelIndex}_$currentWord'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ),
                if (choices.length > 1) ...[
                  SizedBox(height: 4.h),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(choices.length, (i) {
                      final active = i == safePos;
                      return Container(
                        width: active ? 12.w : 5.w,
                        height: 5.h,
                        margin: EdgeInsets.symmetric(horizontal: 2.w),
                        decoration: BoxDecoration(
                          color: active
                              ? primaryColor
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
          ScaleButton(
            onTap: () => onCycleReel(reelIndex, 1),
            child: Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: primaryColor,
                size: 26.r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

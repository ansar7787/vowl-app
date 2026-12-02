import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';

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
  final void Function(int reelIndex, int delta) onCycleReel;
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
    required this.onCycleReel,
    required this.onRevealAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final src = drill.source;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'DRILL ${index + 1} OF $totalCount • REEL LOCK',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: primaryColor,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  src.cefr,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          if (showHint && src.hint.isNotEmpty) ...[
            _buildHintBanner(src.hint, isDark),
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
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: hasChecked
                      ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                      : (isDark ? AppColors.slate800 : AppColors.slate200),
                  width: hasChecked ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    src.question,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                  SizedBox(height: 14.h),
                  _buildLiveSentencePreview(isDark),
                  SizedBox(height: 16.h),
                  Text(
                    'Tap arrows on each reel to lock the exact wording:',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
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
            _buildFeedbackBanner(isDark),
          ],
          if (missCount >= 2 && !(hasChecked && isCorrect)) ...[
            SizedBox(height: 10.h),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRevealAnswer,
                icon: Icon(Icons.visibility_rounded, size: 18.r),
                label: Text(
                  'Show Answer',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          SizedBox(height: 20.h),
        ],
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
                    ? (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                    : primaryColor,
                decoration: TextDecoration.underline,
                decorationThickness: 2,
              ),
            ),
            if (src.sentenceSuffix.isNotEmpty)
              TextSpan(
                text:
                    src.sentenceSuffix.startsWith('.') ||
                        src.sentenceSuffix.startsWith('!') ||
                        src.sentenceSuffix.startsWith(',') ||
                        src.sentenceSuffix.startsWith('?')
                    ? src.sentenceSuffix
                    : ' ${src.sentenceSuffix}',
              ),
          ],
        ),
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
    final currentWord = choices.isNotEmpty ? choices[pos % choices.length] : '';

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
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : VowlMotion.fast,
              child: Text(
                currentWord,
                key: ValueKey('reel_${reelIndex}_$currentWord'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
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

  Widget _buildHintBanner(String hint, bool isDark) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_rounded, color: AppColors.amber500, size: 18.r),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              hint,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.amber200 : AppColors.amber900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner(bool isDark) {
    final color = isCorrect ? AppColors.emerald500 : AppColors.rose500;
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCorrect ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            color: color,
            size: 20.r,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              feedbackText ?? '',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_chrome.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Practice Phase Drill 2: "Native Usage Filter" — pick the natural real-life message.
class IdiomsPracticeSceneCard extends StatelessWidget {
  final PreparedIdiomDrill drill;
  final int index;
  final int totalCount;
  final int? selectedIndex;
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
  final ValueChanged<int> onSelectScene;
  final ValueChanged<String> onSpeak;
  final VoidCallback onRevealAnswer;

  const IdiomsPracticeSceneCard({
    super.key,
    required this.drill,
    required this.index,
    required this.totalCount,
    required this.selectedIndex,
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
    required this.onSelectScene,
    required this.onSpeak,
    required this.onRevealAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
            modeTag: 'Natural use',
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
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        src.word,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                    ),
                    ScaleButton(
                      onTap: () {
                        final idx = selectedIndex;
                        final textToRead =
                            (hasChecked &&
                                isCorrect &&
                                idx != null &&
                                idx >= 0 &&
                                idx < drill.sceneOptions.length)
                            ? drill.sceneOptions[idx]
                            : src.word;
                        onSpeak(textToRead);
                      },
                      child: Container(
                        constraints: BoxConstraints(
                          minWidth: 44.r,
                          minHeight: 44.r,
                        ),
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.volume_up_rounded,
                          color: primaryColor,
                          size: 20.r,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  src.question,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                SizedBox(height: 8.h),
                IdiomsTranslateBar(
                  originalText: '${src.word}\n${src.question}',
                  accentColor: primaryColor,
                  label: context.tr(
                    'idioms_game.translate_prompt',
                    fallback: 'Translate',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          ShakeableWrapper(
            shakeCount: shakeCount,
            duration: const Duration(milliseconds: 220),
            offset: 4.0,
            child: Column(
              children: List.generate(drill.sceneOptions.length, (optIdx) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: _buildSceneTile(optIdx, isDark),
                );
              }),
            ),
          ),
          if (hasChecked && feedbackText != null) ...[
            SizedBox(height: 6.h),
            IdiomsPracticeFeedbackBanner(
              isCorrect: isCorrect,
              message: feedbackText!,
            ),
          ],
          if (missCount >= 2 && !(hasChecked && isCorrect)) ...[
            SizedBox(height: 8.h),
            IdiomsPracticeRevealButton(onRevealAnswer: onRevealAnswer),
          ],
          SizedBox(height: 20.h),
        ],
      ),
      ),
    );
  }

  Widget _buildSceneTile(int optIdx, bool isDark) {
    final text = drill.sceneOptions[optIdx];
    final isSelected = selectedIndex == optIdx;
    final isRightSelected = hasChecked && isSelected && isCorrect;
    final isWrongSelected = hasChecked && isSelected && !isCorrect;

    final borderColor = isRightSelected
        ? AppColors.emerald500
        : (isWrongSelected
              ? AppColors.rose500
              : (isSelected
                    ? primaryColor
                    : (isDark ? AppColors.slate800 : AppColors.slate200)));
    final bgColor = isRightSelected
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.2 : 0.1)
        : (isWrongSelected
              ? AppColors.rose500.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isSelected
                    ? primaryColor.withValues(alpha: isDark ? 0.18 : 0.08)
                    : (isDark ? AppColors.slate900 : Colors.white)));

    return ScaleButton(
      onTap: () => onSelectScene(optIdx),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 56.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 18.r,
              color: isSelected
                  ? borderColor
                  : (isDark ? AppColors.slate400 : AppColors.slate500),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            if (isRightSelected) ...[
              SizedBox(width: 8.w),
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.emerald500,
                size: 20.r,
              ),
            ] else if (isWrongSelected) ...[
              SizedBox(width: 8.w),
              Icon(Icons.cancel_rounded, color: AppColors.rose500, size: 20.r),
            ],
          ],
        ),
      ),
    );
  }
}

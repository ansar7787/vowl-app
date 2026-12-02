import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';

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
    required this.onSelectScene,
    required this.onSpeak,
    required this.onRevealAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                  'DRILL ${index + 1} OF $totalCount • NATIVE USAGE',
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
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.16 : 0.09,
                ),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_rounded,
                    color: AppColors.amber500,
                    size: 18.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      src.hint,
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
            ),
            SizedBox(height: 12.h),
          ],
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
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
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                    ),
                    ScaleButton(
                      onTap: () => onSpeak(src.word),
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
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color: isDark ? Colors.white : AppColors.slate900,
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
            Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                    .withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: (isCorrect ? AppColors.emerald500 : AppColors.rose500)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isCorrect
                        ? Icons.check_circle_rounded
                        : Icons.info_outline_rounded,
                    color: isCorrect ? AppColors.emerald500 : AppColors.rose500,
                    size: 20.r,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      feedbackText!,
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
            ),
          ],
          if (missCount >= 2 && !(hasChecked && isCorrect)) ...[
            SizedBox(height: 8.h),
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
                  fontWeight: FontWeight.w600,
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

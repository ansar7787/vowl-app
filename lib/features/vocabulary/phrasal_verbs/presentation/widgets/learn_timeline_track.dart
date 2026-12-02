import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Animated 3-beat visual timeline (`Before -> Phrasal Verb -> After`) + audio example.
class LearnTimelineTrack extends StatelessWidget {
  final String itemId;
  final TimelineParticleOption active;
  final Color primaryColor;
  final bool isDark;
  final ValueChanged<String> onSpeak;

  const LearnTimelineTrack({
    super.key,
    required this.itemId,
    required this.active,
    required this.primaryColor,
    required this.isDark,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: Container(
        key: ValueKey('${itemId}_${active.particle}'),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.slate800.withValues(alpha: 0.7)
              : AppColors.slate50,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isDark ? AppColors.slate700 : AppColors.slate200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildNode(
                    active.beforeEmoji,
                    active.beforeLabel,
                    isDark,
                  ),
                ),
                _buildArrow(),
                Flexible(
                  flex: 2,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: active.isTarget
                          ? primaryColor.withValues(alpha: 0.16)
                          : AppColors.slate500.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: active.isTarget
                            ? primaryColor
                            : AppColors.slate400,
                      ),
                    ),
                    child: Text(
                      active.phrase,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: active.isTarget
                            ? primaryColor
                            : (isDark
                                  ? AppColors.slate200
                                  : AppColors.slate700),
                      ),
                    ),
                  ),
                ),
                _buildArrow(),
                Expanded(
                  child: _buildNode(
                    active.afterEmoji,
                    active.afterLabel,
                    isDark,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              active.meaning,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : AppColors.slate900,
                height: 1.4,
              ),
            ),
            SizedBox(height: 8.h),
            ScaleButton(
              debounceDuration: const Duration(milliseconds: 180),
              onTap: () => onSpeak(active.example),
              child: Container(
                constraints: BoxConstraints(minHeight: 48.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate900 : Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.play_circle_outline_rounded,
                      size: 18.r,
                      color: primaryColor,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        '"${active.example}"',
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w400,
                          fontStyle: FontStyle.italic,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate700,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 8.h),
            PhrasalTranslateBar(
              originalText:
                  '${active.phrase}: ${active.meaning}\n${active.example}',
              accentColor: primaryColor,
              label: 'Translate meaning & example',
            ),
          ],
        ),
      ).animate().fadeIn(duration: 200.ms),
    );
  }

  Widget _buildArrow() => Padding(
    padding: EdgeInsets.symmetric(horizontal: 6.w),
    child: Icon(Icons.arrow_forward_rounded, size: 18.r, color: primaryColor),
  );

  Widget _buildNode(String emoji, String label, bool isDark) => Container(
    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
    decoration: BoxDecoration(
      color: isDark ? AppColors.slate900 : Colors.white,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: TextStyle(fontSize: 20.sp)),
        SizedBox(height: 4.h),
        Text(
          label,
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.slate200 : AppColors.slate700,
          ),
        ),
      ],
    ),
  );
}

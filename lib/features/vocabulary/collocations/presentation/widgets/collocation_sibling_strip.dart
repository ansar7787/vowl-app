import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';

/// Core rule card + clickable TTS sibling pair chips shown once a Learn pair unlocks.
class CollocationSiblingStrip extends StatelessWidget {
  final String coreRule;
  final List<CollocationSiblingPair> siblings;
  final String? activeAudioLabel;
  final Color primaryColor;
  final ValueChanged<String> onSpeakSibling;

  const CollocationSiblingStrip({
    super.key,
    required this.coreRule,
    required this.siblings,
    required this.activeAudioLabel,
    required this.primaryColor,
    required this.onSpeakSibling,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (coreRule.isNotEmpty)
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: primaryColor,
                  size: 18.r,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'collocations_ui.why_pattern_works',
                          fallback: 'WHY THIS PATTERN WORKS',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: primaryColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        coreRule,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5.sp,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (siblings.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.emerald500.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'collocations_ui.tap_hear_siblings',
                    fallback: 'TAP TO HEAR SIMILAR NATURAL PAIRS',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppColors.emerald500,
                  ),
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: siblings.map((sibling) {
                    final isSpeaking = activeAudioLabel == sibling.audioText;
                    return Semantics(
                      button: true,
                      label: 'Hear collocation ${sibling.pair}',
                      child: ScaleButton(
                        debounceDuration: const Duration(milliseconds: 120),
                        onTap: () => onSpeakSibling(sibling.audioText),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          constraints: BoxConstraints(minHeight: 48.h),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: isSpeaking
                                ? AppColors.emerald500.withValues(alpha: 0.2)
                                : (isDark
                                      ? AppColors.slate800
                                      : AppColors.slate100),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: isSpeaking
                                  ? AppColors.emerald500
                                  : AppColors.emerald500.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSpeaking
                                    ? Icons.graphic_eq_rounded
                                    : Icons.volume_up_rounded,
                                size: 16.r,
                                color: AppColors.emerald500,
                              ),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  sibling.pair,
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.slate900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    if (reduceMotion) return content;
    return content
        .animate()
        .fadeIn(duration: 240.ms)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
  }
}

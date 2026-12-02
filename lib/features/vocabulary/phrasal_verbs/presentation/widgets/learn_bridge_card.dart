import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Interactive toggle contrasting the physical origin vs. everyday idiomatic sense
/// alongside a real-world common mistake check.
class LearnBridgeCard extends StatelessWidget {
  final PhysicalVsIdiomBridge bridge;
  final CommonMistakeNote commonMistake;
  final bool showIdiom;
  final Color primaryColor;
  final ValueChanged<bool> onToggleMode;
  final ValueChanged<String>? onSpeak;

  const LearnBridgeCard({
    super.key,
    required this.bridge,
    required this.commonMistake,
    required this.showIdiom,
    required this.primaryColor,
    required this.onToggleMode,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _BridgeTab(
                  label: 'Literal Meaning',
                  icon: Icons.pan_tool_alt_rounded,
                  isActive: !showIdiom,
                  activeColor: primaryColor,
                  isDark: isDark,
                  onTap: () => onToggleMode(false),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _BridgeTab(
                  label: 'Everyday Idiom',
                  icon: Icons.chat_bubble_outline_rounded,
                  isActive: showIdiom,
                  activeColor: AppColors.indigo500,
                  isDark: isDark,
                  onTap: () => onToggleMode(true),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Container(
              key: ValueKey(showIdiom),
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: (showIdiom ? AppColors.indigo500 : primaryColor)
                    .withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                showIdiom ? bridge.idiom : bridge.physical,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: isDark ? Colors.white : AppColors.slate800,
                ),
              ),
            ),
          ),
          if (commonMistake.right.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.12 : 0.08,
                ),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Watch out',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.amber200 : AppColors.amber900,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  if (commonMistake.wrong.isNotEmpty)
                    Text(
                      '✗ ${commonMistake.wrong}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        color: AppColors.rose500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  SizedBox(height: 2.h),
                  ScaleButton(
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: onSpeak == null
                        ? null
                        : () => onSpeak!(commonMistake.right),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '✓ ${commonMistake.right}',
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                color: AppColors.emerald500,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (onSpeak != null) ...[
                            SizedBox(width: 6.w),
                            Icon(
                              Icons.volume_up_rounded,
                              size: 16.r,
                              color: AppColors.emerald500,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (commonMistake.why.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      commonMistake.why,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w400,
                        color: isDark ? AppColors.slate300 : AppColors.slate700,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          SizedBox(height: 8.h),
          PhrasalTranslateBar(
            originalText:
                '${showIdiom ? bridge.idiom : bridge.physical}'
                '${commonMistake.why.isNotEmpty ? '\n${commonMistake.why}' : ''}',
            accentColor: showIdiom ? AppColors.indigo500 : primaryColor,
            label: 'Translate meaning',
          ),
        ],
      ),
    );
  }
}

class _BridgeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final Color activeColor;
  final bool isDark;
  final VoidCallback onTap;

  const _BridgeTab({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.activeColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 180),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isActive
              ? activeColor
              : (isDark ? AppColors.slate800 : AppColors.slate100),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.r,
              color: isActive
                  ? Colors.white
                  : (isDark ? AppColors.slate300 : AppColors.slate700),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? Colors.white
                      : (isDark ? AppColors.slate200 : AppColors.slate700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

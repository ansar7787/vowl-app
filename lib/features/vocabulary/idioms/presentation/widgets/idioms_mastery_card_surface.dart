import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Front swipeable candidate idiom card for Idioms Mastery.
class IdiomsMasteryCardSurface extends StatelessWidget {
  final String label;
  final Color primaryColor;
  final bool isDark;
  final bool isCompact;
  final bool showPassStamp;
  final bool showLockStamp;
  final double stampIntensity;

  const IdiomsMasteryCardSurface({
    super.key,
    required this.label,
    required this.primaryColor,
    required this.isDark,
    required this.isCompact,
    required this.showPassStamp,
    required this.showLockStamp,
    required this.stampIntensity,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = showLockStamp
        ? AppColors.emerald500
        : (showPassStamp
              ? AppColors.amber500
              : primaryColor.withValues(alpha: 0.35));
    final baseSurface = isDark ? AppColors.slate900 : Colors.white;
    final tintColor = showLockStamp
        ? Color.lerp(baseSurface, AppColors.emerald500, 0.08 * stampIntensity)!
        : (showPassStamp
              ? Color.lerp(
                  baseSurface,
                  AppColors.amber500,
                  0.08 * stampIntensity,
                )!
              : baseSurface);

    return Container(
      key: const ValueKey('idioms_mastery_front_card'),
      width: double.infinity,
      constraints: BoxConstraints(minHeight: isCompact ? 132.h : 158.h),
      padding: EdgeInsets.all(16.r),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tintColor,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: isDark ? 0.18 : 0.11),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 6.w),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    context.tr(
                      'idioms_game.does_it_fit',
                      fallback: 'Does this fit the sentence?',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: primaryColor,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: isCompact ? 18.sp : 21.sp,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showPassStamp)
            Positioned(
              top: 0,
              right: 0,
              child: Opacity(
                opacity: stampIntensity,
                child: _stampBadge('SKIP', AppColors.amber500),
              ),
            ),
          if (showLockStamp)
            Positioned(
              top: 0,
              left: 0,
              child: Opacity(
                opacity: stampIntensity,
                child: _stampBadge('CHOOSE', AppColors.emerald500),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stampBadge(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';

/// Beat 1 (Literal Picture) & Beat 2 (Real Meaning) views for [IdiomsLearnStepperCard].
class IdiomsLearnBeat1Literal extends StatelessWidget {
  final IdiomLearnItem item;
  final Color primaryColor;
  final bool isDark;

  const IdiomsLearnBeat1Literal({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: _boxDeco(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _badge(
            Icons.auto_awesome_mosaic_rounded,
            'METAPHOR FORMULA',
            primaryColor,
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 8.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < item.formulaParts.length; i++) ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    item.formulaParts[i],
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ),
                if (i < item.formulaParts.length - 1)
                  Icon(
                    Icons.add_rounded,
                    size: 16.r,
                    color: primaryColor.withValues(alpha: 0.7),
                  ),
              ],
            ],
          ),
          SizedBox(height: 16.h),
          _badge(
            Icons.visibility_outlined,
            'WHAT THE WORDS PICTURE LITERALLY',
            AppColors.amber500,
          ),
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColors.amber500.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AppColors.amber500.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              item.literalImage,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: isDark ? AppColors.amber200 : AppColors.amber900,
              ),
            ),
          ),
          SizedBox(height: 10.h),
          Text(
            'Do not translate word-for-word! Tap "See Real Meaning" below to uncover what native speakers actually mean.',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }
}

class IdiomsLearnBeat2Meaning extends StatelessWidget {
  final IdiomLearnItem item;
  final Color primaryColor;
  final bool isDark;

  const IdiomsLearnBeat2Meaning({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: _boxDeco(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _badge(
            Icons.lightbulb_rounded,
            'REAL FIGURATIVE MEANING',
            AppColors.emerald500,
          ),
          SizedBox(height: 8.h),
          Text(
            item.figurativeMeaning,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              height: 1.35,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
          if (item.plainEnglish.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.emerald500.withValues(
                  alpha: isDark ? 0.18 : 0.1,
                ),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.emerald500.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'Plain English: ${item.plainEnglish}',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.emerald400 : AppColors.emerald950,
                ),
              ),
            ),
          ],
          if (item.origin.isNotEmpty) ...[
            SizedBox(height: 14.h),
            _badge(
              Icons.history_edu_rounded,
              'WHY PEOPLE SAY IT',
              primaryColor,
            ),
            SizedBox(height: 6.h),
            Text(
              item.origin,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: isDark ? AppColors.slate200 : AppColors.slate800,
              ),
            ),
          ],
          if (item.commonMistake.isNotEmpty) ...[
            SizedBox(height: 14.h),
            _calloutBox(
              icon: Icons.rule_rounded,
              color: AppColors.amber500,
              textColor: isDark ? AppColors.amber200 : AppColors.amber900,
              text: item.commonMistake,
              isDark: isDark,
            ),
          ],
          if (item.avoidWhen.isNotEmpty) ...[
            SizedBox(height: 12.h),
            _calloutBox(
              icon: Icons.warning_amber_rounded,
              color: AppColors.rose500,
              textColor: isDark ? AppColors.red50 : AppColors.red900,
              text: item.avoidWhen,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }
}

Widget _calloutBox({
  required IconData icon,
  required Color color,
  required Color textColor,
  required String text,
  required bool isDark,
}) {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(12.r),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? 0.14 : 0.08),
      borderRadius: BorderRadius.circular(12.r),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.r, color: color),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: textColor,
            ),
          ),
        ),
      ],
    ),
  );
}

BoxDecoration _boxDeco(bool isDark) {
  return BoxDecoration(
    color: isDark ? AppColors.slate900 : Colors.white,
    borderRadius: BorderRadius.circular(18.r),
    border: Border.all(color: isDark ? AppColors.slate800 : AppColors.slate200),
  );
}

Widget _badge(IconData icon, String label, Color color) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16.r, color: color),
      SizedBox(width: 6.w),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: color,
          ),
        ),
      ),
    ],
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_translate_bar.dart';

/// Reusable high-contrast callout banner for tips, warnings, hints, and feedback.
class AcademicWordCalloutBanner extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String message;
  final bool enableTranslation;

  const AcademicWordCalloutBanner({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.message,
    this.enableTranslation = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AcademicWordSpace.tileRadius.r),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
          width: AcademicWordSpace.borderIdle,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 20.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AcademicWordType.label(accentColor)),
                SizedBox(height: 3.h),
                Text(
                  message,
                  style: AcademicWordType.body(
                    AcademicWordPalette.primaryText(isDark),
                  ),
                ),
                if (enableTranslation) ...[
                  SizedBox(height: 6.h),
                  AcademicWordTranslateBar(
                    originalText: message,
                    accentColor: accentColor,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared rounded tag pill used across Learn, Practice, and Mastery headers.
class AcademicWordBadgePill extends StatelessWidget {
  final String label;
  final Color color;
  final bool showBorder;

  const AcademicWordBadgePill({
    super.key,
    required this.label,
    required this.color,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(AcademicWordSpace.pillRadius.r),
        border: showBorder
            ? Border.all(
                color: color.withValues(alpha: 0.32),
                width: AcademicWordSpace.borderIdle,
              )
            : null,
      ),
      child: Text(label, style: AcademicWordType.label(color)),
    );
  }
}

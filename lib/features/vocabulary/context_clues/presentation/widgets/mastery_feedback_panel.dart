import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Supplemental feedback content showing only non-duplicated nuance,
/// collocations, synonyms/antonyms, and everyday usage inside [GameFeedbackCard].
class MasteryFeedbackPanel extends StatelessWidget {
  final VocabularyQuest quest;
  final Color accentColor;

  const MasteryFeedbackPanel({
    super.key,
    required this.quest,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nuance = quest.nuanceDifference;
    final usage = quest.usageExample;
    final collocations = quest.collocations ?? const <String>[];
    final synonyms = quest.synonyms ?? const <String>[];
    final antonyms = quest.antonyms ?? const <String>[];

    if ((nuance == null || nuance.isEmpty) &&
        (usage == null || usage.isEmpty) &&
        collocations.isEmpty &&
        synonyms.isEmpty &&
        antonyms.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : AppColors.slate50,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (nuance != null && nuance.isNotEmpty) ...[
            Text(
              'NUANCE & REAL USAGE',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: accentColor,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              nuance,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.slate200 : AppColors.slate800,
                height: 1.35,
              ),
            ),
          ],
          if (usage != null && usage.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              '"$usage"',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate300 : AppColors.slate700,
              ),
            ),
          ],
          if (collocations.isNotEmpty ||
              synonyms.isNotEmpty ||
              antonyms.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                ...collocations.map((c) => _pill(c, accentColor, isDark)),
                ...synonyms.map(
                  (s) => _pill('= $s', AppColors.emerald500, isDark),
                ),
                ...antonyms.map(
                  (a) => _pill('≠ $a', AppColors.rose500, isDark),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String label, Color color, bool isDark) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : color,
        ),
      ),
    );
  }
}

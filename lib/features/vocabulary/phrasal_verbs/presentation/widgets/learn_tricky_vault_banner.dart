import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';

/// Compact warm-up card surfacing tricky phrasal verbs saved from past mistakes.
class LearnTrickyVaultBanner extends StatelessWidget {
  final List<TrickyVerbEntry> entries;
  final Color primaryColor;
  final ValueChanged<String> onSpeak;
  final ValueChanged<String> onDismissEntry;
  final VoidCallback? onStartQuiz;

  const LearnTrickyVaultBanner({
    super.key,
    required this.entries,
    required this.primaryColor,
    required this.onSpeak,
    required this.onDismissEntry,
    this.onStartQuiz,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              Text(
                'Review missed verbs (${entries.length})',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.amber200 : AppColors.amber900,
                ),
              ),
              if (onStartQuiz != null)
                ScaleButton(
                  debounceDuration: const Duration(milliseconds: 180),
                  onTap: onStartQuiz,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      'Quick quiz',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: entries.take(4).map((entry) {
              final text = entry.example.isNotEmpty
                  ? entry.example
                  : entry.phrase;
              return Container(
                constraints: BoxConstraints(minHeight: 48.h),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate900 : Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.amber500.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ScaleButton(
                        debounceDuration: const Duration(milliseconds: 180),
                        onTap: () => onSpeak(text),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 4.h),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.volume_up_rounded,
                                size: 16.r,
                                color: primaryColor,
                              ),
                              SizedBox(width: 6.w),
                              Flexible(
                                child: Text(
                                  entry.clue.isNotEmpty
                                      ? '${entry.phrase} (≈ ${entry.clue})'
                                      : entry.phrase,
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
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
                    ),
                    SizedBox(width: 6.w),
                    ScaleButton(
                      debounceDuration: const Duration(milliseconds: 180),
                      onTap: () => onDismissEntry(entry.phrase),
                      child: Semantics(
                        label: 'Mark ${entry.phrase} mastered',
                        button: true,
                        child: Padding(
                          padding: EdgeInsets.all(4.w),
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18.r,
                            color: AppColors.emerald500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

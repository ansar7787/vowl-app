import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';

/// Modal bottom sheet showing missed context-clue words and clue-strategy accuracy.
class ContextCluesVaultSheet extends StatelessWidget {
  final List<WeakClueEntry> entries;
  final List<ClueTypeAccuracy> clueStats;
  final Color accentColor;
  final VoidCallback onClearVault;

  const ContextCluesVaultSheet({
    super.key,
    required this.entries,
    required this.clueStats,
    required this.accentColor,
    required this.onClearVault,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.slate900 : Colors.white;
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewPadding.bottom > 0
        ? mediaQuery.viewPadding.bottom
        : mediaQuery.padding.bottom;
    final bottomPadding = math.max(20.0, 20.h) + bottomInset;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.85),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomPadding),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.slate700 : AppColors.slate300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Words to Review',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                  ),
                  if (entries.isNotEmpty || clueStats.isNotEmpty)
                    TextButton(
                      onPressed: onClearVault,
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.rose500,
                        ),
                      ),
                    ),
                ],
              ),
              if (clueStats.isNotEmpty) ...[
                SizedBox(height: 8.h),
                Builder(
                  builder: (context) {
                    final tip = ContextCluesWeakVault.buildStrategyTip(
                      clueStats,
                    );
                    if (tip == null) return const SizedBox.shrink();
                    return Container(
                      margin: EdgeInsets.only(bottom: 10.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.16 : 0.08,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        tip,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate800,
                        ),
                      ),
                    );
                  },
                ),
                Text(
                  'Your clue strengths',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: clueStats.map((s) {
                    final pct = (s.rate * 100).round();
                    final tone = pct >= 75
                        ? AppColors.emerald500
                        : (pct >= 50 ? AppColors.amber500 : AppColors.rose500);
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: tone.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        '${s.clueType}: $pct% (${s.hits}/${s.attempts})',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : tone,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: 14.h),
              Text(
                'Missed words',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
              SizedBox(height: 8.h),
              if (entries.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  child: Text(
                    'No missed words yet. Missed words will show up here for review.',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      color: isDark ? AppColors.slate300 : AppColors.slate600,
                    ),
                  ),
                )
              else
                ...entries.map(
                  (entry) => Container(
                    margin: EdgeInsets.only(bottom: 10.h),
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate800 : AppColors.slate50,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isDark ? AppColors.slate700 : AppColors.slate200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${entry.word} • ${entry.clueType}',
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                              ),
                              if (entry.meaning.isNotEmpty) ...[
                                SizedBox(height: 3.h),
                                Text(
                                  entry.meaning,
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? AppColors.slate300
                                        : AppColors.slate700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        TtsSpeakerButtonWidget(
                          text: entry.word,
                          color: accentColor,
                          size: 20.r,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Mastery Beat 2: Fast 1-tap Twin Flip (Pronoun-Split or Opposite Reverse reflex).
class MasteryTwinFlipCard extends StatelessWidget {
  final VocabularyQuest quest;
  final String lockedPhrase;
  final String prompt;
  final List<String> options;
  final String? selectedChoice;
  final Color primaryColor;
  final ValueChanged<String> onSelectChoice;
  final ValueChanged<String> onSpeak;

  const MasteryTwinFlipCard({
    super.key,
    required this.quest,
    required this.lockedPhrase,
    required this.prompt,
    required this.options,
    required this.selectedChoice,
    required this.primaryColor,
    required this.onSelectChoice,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final example = quest.usageExample ?? quest.contextSentence ?? lockedPhrase;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: AppColors.emerald500.withValues(alpha: 0.55),
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  'BEAT 2/2 • TWIN FLIP',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: primaryColor,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emerald500,
                      size: 16.r,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      lockedPhrase,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emerald500,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: () => onSpeak(example),
                child: Semantics(
                  label: 'Listen to $lockedPhrase example',
                  button: true,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 48.w,
                      minHeight: 48.h,
                    ),
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: primaryColor,
                      size: 20.r,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          Text(
            '"$example"',
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5.sp,
              fontStyle: FontStyle.italic,
              color: isDark ? AppColors.slate300 : AppColors.slate600,
              height: 1.35,
            ),
          ),

          SizedBox(height: 14.h),

          Text(
            prompt,
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),

          SizedBox(height: 12.h),

          ...options.asMap().entries.map((entry) {
            final idx = entry.key;
            final choice = entry.value;
            final isPicked = selectedChoice == choice;
            final keycap = String.fromCharCode(65 + idx);
            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: selectedChoice != null
                    ? null
                    : () => onSelectChoice(choice),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: 54.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: isPicked
                        ? primaryColor
                        : (isDark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: isPicked
                          ? primaryColor
                          : primaryColor.withValues(alpha: 0.35),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28.w,
                        height: 28.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isPicked
                              ? Colors.white.withValues(alpha: 0.22)
                              : primaryColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          keycap,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: isPicked ? Colors.white : primaryColor,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Text(
                          choice,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: isPicked
                                ? Colors.white
                                : (isDark ? Colors.white : AppColors.slate900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.08, end: 0);
  }
}

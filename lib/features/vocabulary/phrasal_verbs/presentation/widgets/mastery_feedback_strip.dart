import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Supplemental feedback strip rendered inside GameFeedbackCard for Mastery.
/// Displays literal-vs-figurative insight and tap-to-listen sibling contrasts.
class MasteryFeedbackStrip extends StatelessWidget {
  final VocabularyQuest quest;
  final Color accentColor;
  final ValueChanged<String> onSpeak;

  const MasteryFeedbackStrip({
    super.key,
    required this.quest,
    required this.accentColor,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final literalText = quest.literalVsFigurative ?? '';
    final siblings = quest.relatedWords ?? const <String>[];
    if (literalText.isEmpty && siblings.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (literalText.isNotEmpty)
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: isDark
                  ? accentColor.withValues(alpha: 0.1)
                  : AppColors.slate50,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: accentColor.withValues(alpha: 0.25)),
            ),
            child: Text(
              literalText,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5.sp,
                height: 1.4,
                color: isDark ? AppColors.slate200 : AppColors.slate800,
              ),
            ),
          ),
        if (siblings.isNotEmpty) ...[
          SizedBox(height: 10.h),
          Text(
            'Compare other endings with ${quest.word ?? 'this verb'}',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
          SizedBox(height: 6.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: siblings.map((entry) {
              final phrase = entry.split('=').first.trim();
              return ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: () => onSpeak(phrase),
                child: Container(
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 15.r,
                        color: accentColor,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          entry,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        SizedBox(height: 8.h),
        PhrasalTranslateBar(
          originalText: [
            if (literalText.isNotEmpty) literalText,
            if (siblings.isNotEmpty) siblings.join('\n'),
          ].join('\n'),
          accentColor: accentColor,
          label: 'Translate notes',
        ),
      ],
    );
  }
}

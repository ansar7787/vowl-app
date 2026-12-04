import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Situation prompt & hint banner shown above [IdiomsMasterySwipeDeck].
class IdiomsMasterySituationCard extends StatelessWidget {
  final VocabularyQuest quest;
  final int comboStreak;
  final bool isCompact;
  final bool isAnswered;
  final bool highlightEvidence;
  final Color primaryColor;
  final ValueChanged<String>? onSpeak;

  const IdiomsMasterySituationCard({
    super.key,
    required this.quest,
    required this.comboStreak,
    required this.isCompact,
    this.isAnswered = false,
    this.highlightEvidence = false,
    required this.primaryColor,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clueTag = quest.clueType ?? 'Everyday English';
    final cleanPrompt = quest.instruction
        .replaceAll(RegExp(r'\b[A-Z][a-z]+:\s*'), '')
        .replaceAll('___', 'blank');
    final spoken =
        (isAnswered && (quest.textToSpeak?.trim().isNotEmpty ?? false))
        ? quest.textToSpeak!
        : cleanPrompt;

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        clueTag,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                      ),
                    ),
                    if (comboStreak >= 2)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber500.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: AppColors.amber500.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 14.r,
                              color: AppColors.amber500,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              '$comboStreak in a row',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.amber200
                                    : AppColors.amber900,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (onSpeak != null) ...[
                SizedBox(width: 8.w),
                ScaleButton(
                  onTap: () => onSpeak!(spoken),
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 40.r,
                      minHeight: 40.r,
                    ),
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      size: 18.r,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 10.h),
          _buildHighlightedInstruction(isDark),
        ],
      ),
    );
  }

  Widget _buildHighlightedInstruction(bool isDark) {
    final text = quest.instruction;
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: isCompact ? 15.sp : 16.sp,
      fontWeight: FontWeight.w600,
      height: 1.45,
      color: isDark ? Colors.white : AppColors.slate900,
    );

    final blankParts = text.split('___');
    final evidence = highlightEvidence
        ? (quest.evidenceWords ?? const <String>[])
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];

    final spans = <InlineSpan>[];
    for (var i = 0; i < blankParts.length; i++) {
      _appendSegmentWithEvidence(spans, blankParts[i], baseStyle, evidence);
      if (i < blankParts.length - 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.6),
                  width: 1.4,
                ),
              ),
              child: Text(
                '?',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: isCompact ? 13.sp : 14.sp,
                  fontWeight: FontWeight.w800,
                  color: primaryColor,
                ),
              ),
            ),
          ),
        );
      }
    }

    return Text.rich(TextSpan(children: spans));
  }

  void _appendSegmentWithEvidence(
    List<InlineSpan> spans,
    String segment,
    TextStyle baseStyle,
    List<String> evidence,
  ) {
    if (segment.isEmpty) return;
    if (evidence.isEmpty) {
      spans.add(TextSpan(text: segment, style: baseStyle));
      return;
    }

    final lowerSeg = segment.toLowerCase();
    var cursor = 0;
    while (cursor < segment.length) {
      var bestIdx = -1;
      var bestLen = 0;
      for (final word in evidence) {
        final found = lowerSeg.indexOf(word.toLowerCase(), cursor);
        if (found >= 0 && (bestIdx < 0 || found < bestIdx)) {
          bestIdx = found;
          bestLen = word.length;
        }
      }
      if (bestIdx < 0) {
        spans.add(TextSpan(text: segment.substring(cursor), style: baseStyle));
        break;
      }
      if (bestIdx > cursor) {
        spans.add(
          TextSpan(text: segment.substring(cursor, bestIdx), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: segment.substring(bestIdx, bestIdx + bestLen),
          style: baseStyle.copyWith(
            color: primaryColor,
            fontWeight: FontWeight.w800,
            decoration: TextDecoration.underline,
            decorationColor: primaryColor.withValues(alpha: 0.45),
            decorationThickness: 2,
          ),
        ),
      );
      cursor = bestIdx + bestLen;
    }
  }
}

/// Hint banner rendered when hint is unlocked during Mastery Swipe Rush.
class IdiomsMasteryHintBanner extends StatelessWidget {
  final String hint;

  const IdiomsMasteryHintBanner({super.key, required this.hint});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_rounded, color: AppColors.amber500, size: 18.r),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              hint,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.amber200 : AppColors.amber900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Accessible bottom Pass / Lock In controls for Mastery Swipe Rush.
class IdiomsMasteryActionButtons extends StatelessWidget {
  final bool isAnswered;
  final VoidCallback onSwipeLeftPass;
  final VoidCallback onSwipeRightLock;

  const IdiomsMasteryActionButtons({
    super.key,
    required this.isAnswered,
    required this.onSwipeLeftPass,
    required this.onSwipeRightLock,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Expanded(
          child: ScaleButton(
            debounceDuration: const Duration(milliseconds: 120),
            onTap: isAnswered ? null : onSwipeLeftPass,
            child: Container(
              constraints: BoxConstraints(minHeight: 52.h),
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.16 : 0.1,
                ),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.close_rounded,
                    color: AppColors.amber500,
                    size: 20.r,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      context.tr('idioms_game.pass', fallback: 'Skip'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.amber200 : AppColors.amber900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: ScaleButton(
            debounceDuration: const Duration(milliseconds: 120),
            onTap: isAnswered ? null : onSwipeRightLock,
            child: Container(
              constraints: BoxConstraints(minHeight: 52.h),
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              decoration: BoxDecoration(
                color: AppColors.emerald500,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_rounded, color: Colors.white, size: 20.r),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      context.tr('idioms_game.lock_in', fallback: 'Choose'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';

/// Accessible pole selector pill used above the split-curtain comparison card.
class LearnPoleButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color activeColor;
  final bool isDark;
  final VoidCallback onTap;

  const LearnPoleButton({
    super.key,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isActive
              ? activeColor.withValues(alpha: isDark ? 0.2 : 0.12)
              : (isDark ? AppColors.slate900 : Colors.white),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isActive
                ? activeColor
                : (isDark ? AppColors.slate800 : AppColors.slate200),
            width: isActive ? 2.0 : 1.2,
          ),
        ),
        child: Center(
          child: Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: isActive
                  ? activeColor
                  : (isDark ? AppColors.slate300 : AppColors.slate700),
            ),
          ),
        ),
      ),
    );
  }
}

/// Single pole reality panel inside [LearnSplitCurtainCard].
class LearnRealityPanel extends StatelessWidget {
  final LearnSideData side;
  final String badgeText;
  final Color accent;
  final bool isDark;
  final VoidCallback onSpeakWord;
  final VoidCallback onSpeakSentence;

  const LearnRealityPanel({
    super.key,
    required this.side,
    required this.badgeText,
    required this.accent,
    required this.isDark,
    required this.onSpeakWord,
    required this.onSpeakSentence,
  });

  @override
  Widget build(BuildContext context) {
    final panelTranslatableText = [
      '${side.word}: ${side.headline}',
      if (side.sentence.trim().isNotEmpty) '"${side.sentence}"',
      if (side.outcome.trim().isNotEmpty) side.outcome,
    ].join('\n\n');

    return AntonymTranslatableArea(
      textToTranslate: panelTranslatableText,
      primaryColor: accent,
      buttonSize: 18,
      builder: (context, translateAction, translatedBanner) => Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 216.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: isDark ? 0.12 : 0.06),
              isDark ? AppColors.slate900 : Colors.white,
            ],
          ),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8.w,
                    runSpacing: 4.h,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          badgeText,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                      if (side.partOfSpeech.isNotEmpty)
                        Text(
                          side.partOfSpeech,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontStyle: FontStyle.italic,
                            color: isDark
                                ? AppColors.slate400
                                : AppColors.slate500,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                translateAction,
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (side.sideEmoji.isNotEmpty) ...[
                  Container(
                    width: 40.r,
                    height: 40.r,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: accent.withValues(alpha: 0.3)),
                    ),
                    child: Center(
                      child: Text(
                        side.sideEmoji,
                        style: TextStyle(fontSize: 20.sp),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        side.word,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 24.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                      if (side.ipa.isNotEmpty)
                        Text(
                          side.ipa,
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            color: isDark
                                ? AppColors.slate400
                                : AppColors.slate600,
                          ),
                        ),
                    ],
                  ),
                ),
                ScaleButton(
                  onTap: onSpeakWord,
                  child: Container(
                    width: 48.r,
                    height: 48.r,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: accent,
                      size: 22.r,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              side.headline,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.5.sp,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.1 : 0.06),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildHighlightedSentence(
                      sentence: side.sentence,
                      targetWord: side.word,
                      accent: accent,
                      isDark: isDark,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  ScaleButton(
                    onTap: onSpeakSentence,
                    child: SizedBox(
                      width: 40.r,
                      height: 40.r,
                      child: Icon(
                        Icons.play_circle_fill_rounded,
                        color: accent,
                        size: 26.r,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (side.outcome.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.bolt_rounded, size: 16.r, color: accent),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      side.outcome,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.slate300 : AppColors.slate700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            ?translatedBanner,
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightedSentence({
    required String sentence,
    required String targetWord,
    required Color accent,
    required bool isDark,
  }) {
    final trimmed = targetWord.trim();
    if (trimmed.isEmpty) {
      return Text(
        '"$sentence"',
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          height: 1.5,
          color: isDark ? AppColors.slate200 : AppColors.slate800,
        ),
      );
    }

    final regex = RegExp(
      '\\b${RegExp.escape(trimmed)}\\b',
      caseSensitive: false,
    );
    final spans = <InlineSpan>[const TextSpan(text: '"')];
    var cursor = 0;

    for (final match in regex.allMatches(sentence)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: sentence.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: accent,
            decoration: TextDecoration.underline,
            decorationColor: accent.withValues(alpha: 0.6),
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < sentence.length) {
      spans.add(TextSpan(text: sentence.substring(cursor)));
    }
    spans.add(const TextSpan(text: '"'));

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          height: 1.5,
          color: isDark ? AppColors.slate200 : AppColors.slate800,
        ),
        children: spans,
      ),
      softWrap: true,
    );
  }
}

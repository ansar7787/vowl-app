import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';

/// Clean segmented pole selector used above the Learn comparison card.
class LearnPoleSegmentedControl extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final bool showOpposite;
  final bool isDark;
  final ValueChanged<bool> onSelectSide;

  const LearnPoleSegmentedControl({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.showOpposite,
    required this.isDark,
    required this.onSelectSide,
  });

  @override
  Widget build(BuildContext context) {
    final trackBg = isDark ? AppColors.slate900 : AppColors.slate100;
    final trackBorder = isDark ? AppColors.slate800 : AppColors.slate200;

    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: trackBorder, width: 1.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentTab(
              label: leftLabel,
              isActive: !showOpposite,
              dotColor: isDark ? AppColors.indigo400 : AppColors.indigo600,
              isDark: isDark,
              onTap: () => onSelectSide(false),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            child: Semantics(
              button: true,
              label: 'Switch between $leftLabel and $rightLabel',
              child: ScaleButton(
                onTap: () => onSelectSide(!showOpposite),
                child: SizedBox(
                  width: 32.r,
                  height: 36.r,
                  child: Icon(
                    Icons.compare_arrows_rounded,
                    size: 18.r,
                    color: isDark ? AppColors.slate400 : AppColors.slate500,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _SegmentTab(
              label: rightLabel,
              isActive: showOpposite,
              dotColor: isDark ? AppColors.amber400 : const Color(0xFFB45309),
              isDark: isDark,
              onTap: () => onSelectSide(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color dotColor;
  final bool isDark;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.isActive,
    required this.dotColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? AppColors.slate800 : Colors.white;
    final activeText = isDark ? Colors.white : AppColors.slate900;
    final inactiveText = isDark ? AppColors.slate400 : AppColors.slate600;

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: ScaleButton(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: 42.h),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: isActive ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
            border: isActive
                ? Border.all(
                    color: isDark ? AppColors.slate700 : AppColors.slate200,
                    width: 1.0,
                  )
                : null,
            boxShadow: isActive && !isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7.r,
                height: 7.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? dotColor
                      : dotColor.withValues(alpha: isDark ? 0.45 : 0.4),
                ),
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: 0.3,
                      color: isActive ? activeText : inactiveText,
                    ),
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

/// Clean opaque vocabulary card panel inside [LearnSplitCurtainCard].
class LearnRealityPanel extends StatelessWidget {
  final LearnSideData side;
  final String badgeText;
  final bool isOpposite;
  final bool isDark;
  final VoidCallback onSpeakWord;
  final VoidCallback onSpeakSentence;

  const LearnRealityPanel({
    super.key,
    required this.side,
    required this.badgeText,
    required this.isOpposite,
    required this.isDark,
    required this.onSpeakWord,
    required this.onSpeakSentence,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg = isOpposite
        ? (isDark
              ? AppColors.amber500.withValues(alpha: 0.16)
              : AppColors.amber100)
        : (isDark
              ? AppColors.indigo500.withValues(alpha: 0.18)
              : AppColors.indigo50);
    final accentInk = isOpposite
        ? (isDark ? AppColors.amber400 : const Color(0xFFB45309))
        : (isDark ? AppColors.indigo400 : AppColors.indigo600);
    final controlAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final cardBg = isDark ? AppColors.slate900 : Colors.white;
    final cardBorder = isDark ? AppColors.slate800 : AppColors.slate200;
    final sentenceBg = isDark
        ? AppColors.slate800.withValues(alpha: 0.55)
        : AppColors.slate50;
    final sentenceBorder = isDark ? AppColors.slate700 : AppColors.slate200;
    final primaryInk = isDark ? Colors.white : AppColors.slate900;
    final secondaryInk = isDark ? AppColors.slate300 : AppColors.slate700;

    final panelTranslatableText = [
      '${side.word}: ${side.headline}',
      if (side.sentence.trim().isNotEmpty) '"${side.sentence}"',
      if (side.outcome.trim().isNotEmpty) side.outcome,
    ].join('\n\n');

    return AntonymTranslatableArea(
      textToTranslate: panelTranslatableText,
      primaryColor: controlAccent,
      buttonSize: 18,
      builder: (context, translateAction, translatedBanner) => Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 196.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: cardBorder, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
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
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          badgeText,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: accentInk,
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
            SizedBox(height: 14.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (side.sideEmoji.isNotEmpty) ...[
                  Container(
                    width: 42.r,
                    height: 42.r,
                    decoration: BoxDecoration(
                      color: sentenceBg,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: sentenceBorder),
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
                          color: primaryInk,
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
                Semantics(
                  button: true,
                  label: 'Pronounce ${side.word}',
                  child: ScaleButton(
                    onTap: onSpeakWord,
                    child: Container(
                      width: 46.r,
                      height: 46.r,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : AppColors.indigo50,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? AppColors.slate700
                              : AppColors.indigo500.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Icon(
                        Icons.volume_up_rounded,
                        color: controlAccent,
                        size: 22.r,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text(
              side.headline,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: secondaryInk,
              ),
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: sentenceBg,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: sentenceBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildHighlightedSentence(
                      sentence: side.sentence,
                      targetWord: side.word,
                      highlightInk: accentInk,
                      isDark: isDark,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Semantics(
                    button: true,
                    label: 'Listen to example sentence',
                    child: ScaleButton(
                      onTap: onSpeakSentence,
                      child: SizedBox(
                        width: 40.r,
                        height: 40.r,
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          color: controlAccent,
                          size: 26.r,
                        ),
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
                  Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    size: 16.r,
                    color: accentInk,
                  ),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      side.outcome,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w500,
                        color: secondaryInk,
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
    required Color highlightInk,
    required bool isDark,
  }) {
    final baseTextColor = isDark ? AppColors.slate200 : AppColors.slate800;
    final trimmed = targetWord.trim();
    if (trimmed.isEmpty) {
      return Text(
        '"$sentence"',
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          height: 1.5,
          color: baseTextColor,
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
            color: highlightInk,
            decoration: TextDecoration.underline,
            decorationColor: highlightInk.withValues(alpha: 0.6),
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
          color: baseTextColor,
        ),
        children: spans,
      ),
      softWrap: true,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';

/// Guided Counter-Dialogue Builder where learners reverse Speaker A's anchors.
class PracticeCounterDialogueView extends StatelessWidget {
  final PracticeExerciseItem exercise;
  final List<String?> placedWords;
  final int? activeSlotIndex;
  final Set<int> lockedIndices;
  final int shakeCount;
  final bool isComplete;
  final ValueChanged<String> onTapPoolWord;
  final ValueChanged<int> onSelectSlot;
  final ValueChanged<String> onSpeakLine;
  final VoidCallback? onSpeakReply;

  const PracticeCounterDialogueView({
    super.key,
    required this.exercise,
    required this.placedWords,
    this.activeSlotIndex,
    required this.lockedIndices,
    required this.shakeCount,
    required this.isComplete,
    required this.onTapPoolWord,
    required this.onSelectSlot,
    required this.onSpeakLine,
    this.onSpeakReply,
  });

  String _buildCompletedReplyText() {
    return exercise.speakerBTemplate.replaceAllMapped(RegExp(r'\{(\d+)\}'), (
      m,
    ) {
      final idx = int.tryParse(m.group(1) ?? '') ?? 0;
      if (idx >= 0 && idx < placedWords.length && placedWords[idx] != null) {
        return placedWords[idx]!;
      }
      return '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usedSet = placedWords.whereType<String>().toSet();
    final speakerAText = exercise.speakerALine
        .replaceAll(RegExp(r'[\[\]]'), '')
        .trim();
    final allPlaced =
        placedWords.isNotEmpty &&
        placedWords.every((w) => w != null && w.isNotEmpty);
    final completedReplyText = allPlaced ? _buildCompletedReplyText() : '';
    final replyAccent = isComplete ? AppColors.emerald500 : AppColors.indigo500;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (exercise.instruction.isNotEmpty) ...[
          AntonymTranslatableArea(
            textToTranslate: exercise.instruction,
            primaryColor: AppColors.indigo500,
            buttonSize: 16,
            builder: (context, translateAction, translatedBanner) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        exercise.instruction,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.5.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.slate300
                              : AppColors.slate700,
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    TtsSpeakerButtonWidget(
                      text: exercise.instruction,
                      color: AppColors.indigo500,
                      size: 16,
                    ),
                    SizedBox(width: 4.w),
                    translateAction,
                  ],
                ),
                ?translatedBanner,
              ],
            ),
          ),
          SizedBox(height: 12.h),
        ],

        // ── Speaker A Statement Bubble ────────────────────────────────────
        AntonymTranslatableArea(
          textToTranslate: speakerAText,
          primaryColor: AppColors.rose500,
          buttonSize: 17,
          builder: (context, translateAction, translatedBanner) => Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: AppColors.rose500.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      context.tr(
                        'antonym_search_ui.practice_speaker_a',
                        fallback: 'Message',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.rose500,
                      ),
                    ),
                    const Spacer(),
                    translateAction,
                    SizedBox(width: 4.w),
                    ScaleButton(
                      onTap: () => onSpeakLine(speakerAText),
                      child: SizedBox(
                        width: 36.r,
                        height: 36.r,
                        child: Icon(
                          Icons.volume_up_rounded,
                          size: 18.r,
                          color: AppColors.rose500,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                _buildHighlightedSpeakerA(context, isDark),
                ?translatedBanner,
              ],
            ),
          ),
        ),
        SizedBox(height: 12.h),

        // ── Speaker B Opposite Reply Builder ──────────────────────────────
        ShakeableWrapper(
          shakeCount: shakeCount,
          offset: 4,
          duration: const Duration(milliseconds: 220),
          child: AntonymTranslatableArea(
            textToTranslate: completedReplyText,
            primaryColor: replyAccent,
            buttonSize: 17,
            builder: (context, translateAction, translatedBanner) => Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate900 : Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: isComplete
                      ? AppColors.emerald500
                      : AppColors.indigo500.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        context.tr(
                          'antonym_search_ui.practice_your_reply',
                          fallback: 'Your reply',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: replyAccent,
                        ),
                      ),
                      const Spacer(),
                      if (allPlaced) ...[translateAction, SizedBox(width: 4.w)],
                      if (onSpeakReply != null && allPlaced)
                        ScaleButton(
                          onTap: onSpeakReply,
                          child: SizedBox(
                            width: 36.r,
                            height: 36.r,
                            child: Icon(
                              Icons.volume_up_rounded,
                              size: 18.r,
                              color: replyAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  _buildSpeakerBSlots(context, isDark),
                  ?translatedBanner,
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: 16.h),

        // ── Shared Word Pool ──────────────────────────────────────────────
        if (!isComplete) ...[
          Text(
            context.tr(
              'antonym_search_ui.practice_tap_word_fill',
              fallback: 'Tap words below to fill the blanks',
            ),
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 10.w,
            runSpacing: 10.h,
            children: exercise.wordPool.map((word) {
              final isUsed = usedSet.contains(word);
              return ScaleButton(
                key: ValueKey('pool_$word'),
                onTap: isUsed ? null : () => onTapPoolWord(word),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: isUsed ? 0.35 : 1.0,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 96.w,
                      minHeight: 48.h,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate900 : Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isUsed
                            ? (isDark ? AppColors.slate800 : AppColors.slate200)
                            : AppColors.indigo500.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      word,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildHighlightedSpeakerA(BuildContext context, bool isDark) {
    final regex = RegExp(r'\[([^\]]+)\]');
    final line = exercise.speakerALine;
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in regex.allMatches(line)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: line.substring(cursor, match.start)));
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 2.w),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: AppColors.rose500.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              match.group(1)!,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.rose500,
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          height: 1.55,
          color: isDark ? AppColors.slate200 : AppColors.slate800,
        ),
        children: spans,
      ),
      softWrap: true,
    );
  }

  Widget _buildSpeakerBSlots(BuildContext context, bool isDark) {
    final regex = RegExp(r'\{(\d+)\}');
    final template = exercise.speakerBTemplate;
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in regex.allMatches(template)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: template.substring(cursor, match.start)));
      }
      final idx = int.tryParse(match.group(1) ?? '') ?? 0;
      final word = idx < placedWords.length ? placedWords[idx] : null;
      final isLocked = lockedIndices.contains(idx);
      final isFocused = !isComplete && !isLocked && activeSlotIndex == idx;

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
            child: ScaleButton(
              onTap: (!isLocked && !isComplete)
                  ? () => onSelectSlot(idx)
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                constraints: BoxConstraints(minWidth: 74.w, minHeight: 36.h),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isLocked || isComplete
                      ? AppColors.emerald500.withValues(alpha: 0.16)
                      : (word != null
                            ? AppColors.indigo500.withValues(alpha: 0.15)
                            : (isFocused
                                  ? AppColors.indigo500.withValues(alpha: 0.1)
                                  : (isDark
                                        ? AppColors.slate800
                                        : AppColors.slate100))),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: isLocked || isComplete
                        ? AppColors.emerald500
                        : (word != null || isFocused
                              ? AppColors.indigo500
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300)),
                    width: isFocused ? 2.2 : 1.5,
                  ),
                ),
                child: Text(
                  word ?? '#${idx + 1}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: isLocked || isComplete
                        ? AppColors.emerald500
                        : (word != null || isFocused
                              ? AppColors.indigo500
                              : (isDark
                                    ? AppColors.slate400
                                    : AppColors.slate500)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < template.length) {
      spans.add(TextSpan(text: template.substring(cursor)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 15.sp,
          height: 1.65,
          color: isDark ? Colors.white : AppColors.slate900,
        ),
        children: spans,
      ),
      softWrap: true,
    );
  }
}

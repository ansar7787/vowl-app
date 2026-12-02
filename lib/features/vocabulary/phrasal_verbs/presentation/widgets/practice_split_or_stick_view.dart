import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Practice Mini-Game 2: Split-or-Stick Two-Track Rail.
/// Supports both drag-and-drop of the object/pronoun pill and direct 1-tap.
class PracticeSplitOrStickView extends StatelessWidget {
  final SplitOrStickExercise exercise;
  final Set<String> foundTracks;
  final String? lastRejectedTrack;
  final bool isSolved;
  final Color primaryColor;
  final ValueChanged<String> onTryTrack;

  const PracticeSplitOrStickView({
    super.key,
    required this.exercise,
    required this.foundTracks,
    required this.lastRejectedTrack,
    required this.isSolved,
    required this.primaryColor,
    required this.onTryTrack,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final requiredCount = exercise.validTracks.length;
    final foundCount = foundTracks.length;

    final pillChip = Container(
      constraints: BoxConstraints(minHeight: 48.h),
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.drag_indicator_rounded, color: Colors.white, size: 18.r),
          SizedBox(width: 6.w),
          Text(
            '"${exercise.pill}"',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Instruction + Draggable Pill Dock
        Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isDark ? AppColors.slate800 : AppColors.slate200,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      requiredCount > 1
                          ? 'Place "${exercise.pill}" in every valid spot ($foundCount/$requiredCount):'
                          : 'Place "${exercise.pill}" in the right spot ($foundCount/$requiredCount):',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      exercise.isPronoun ? 'Pronoun' : 'Noun phrase',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              isSolved
                  ? pillChip
                  : Draggable<String>(
                      data: exercise.pill,
                      feedback: Material(
                        color: Colors.transparent,
                        child: pillChip,
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.35,
                        child: pillChip,
                      ),
                      child: pillChip,
                    ),
              SizedBox(height: 8.h),
              PhrasalTranslateBar(
                originalText:
                    '${exercise.sentencePrefix} ${exercise.verb} ${exercise.particle} ${exercise.pill} ${exercise.sentenceSuffix}'
                        .trim(),
                accentColor: primaryColor,
                label: 'Translate sentence',
              ),
            ],
          ),
        ),

        SizedBox(height: 14.h),

        // Track A: Split
        _RailTrackCard(
          trackId: 'split',
          label: 'TRACK A • SPLIT',
          sentence:
              '${exercise.sentencePrefix} ${exercise.verb} [ ${foundTracks.contains('split') ? exercise.pill : '___'} ] ${exercise.particle} ${exercise.sentenceSuffix}',
          isFound: foundTracks.contains('split'),
          isRejected: lastRejectedTrack == 'split',
          isDark: isDark,
          primaryColor: primaryColor,
          isSolved: isSolved,
          onActivate: () => onTryTrack('split'),
        ),

        SizedBox(height: 12.h),

        // Track B: Together
        _RailTrackCard(
          trackId: 'together',
          label: 'TRACK B • TOGETHER',
          sentence:
              '${exercise.sentencePrefix} ${exercise.verb} ${exercise.particle} [ ${foundTracks.contains('together') ? exercise.pill : '___'} ] ${exercise.sentenceSuffix}',
          isFound: foundTracks.contains('together'),
          isRejected: lastRejectedTrack == 'together',
          isDark: isDark,
          primaryColor: primaryColor,
          isSolved: isSolved,
          onActivate: () => onTryTrack('together'),
        ),
      ],
    );
  }
}

class _RailTrackCard extends StatelessWidget {
  final String trackId;
  final String label;
  final String sentence;
  final bool isFound;
  final bool isRejected;
  final bool isDark;
  final Color primaryColor;
  final bool isSolved;
  final VoidCallback onActivate;

  const _RailTrackCard({
    required this.trackId,
    required this.label,
    required this.sentence,
    required this.isFound,
    required this.isRejected,
    required this.isDark,
    required this.primaryColor,
    required this.isSolved,
    required this.onActivate,
  });

  @override
  Widget build(BuildContext context) {
    final Color borderColor = isFound
        ? AppColors.emerald500
        : (isRejected
              ? AppColors.rose500
              : (isDark ? AppColors.slate700 : AppColors.slate300));
    final Color bgColor = isFound
        ? AppColors.emerald500.withValues(alpha: isDark ? 0.15 : 0.08)
        : (isRejected
              ? AppColors.rose500.withValues(alpha: isDark ? 0.12 : 0.06)
              : (isDark ? AppColors.slate900 : Colors.white));

    return DragTarget<String>(
      onAcceptWithDetails: (_) {
        if (!isSolved) onActivate();
      },
      builder: (context, candidateData, _) {
        final isHovering = candidateData.isNotEmpty;
        return ScaleButton(
          debounceDuration: const Duration(milliseconds: 180),
          onTap: isSolved ? null : onActivate,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: BoxConstraints(minHeight: 72.h),
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: isHovering
                  ? primaryColor.withValues(alpha: 0.12)
                  : bgColor,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isHovering ? primaryColor : borderColor,
                width: isFound || isHovering ? 2 : 1.3,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isFound
                              ? AppColors.emerald500
                              : (isRejected ? AppColors.rose500 : primaryColor),
                        ),
                      ),
                      SizedBox(height: 6.h),
                      _buildHighlightedTrackSentence(
                        sentence: sentence,
                        isFound: isFound,
                        isDark: isDark,
                        accent: isFound ? AppColors.emerald500 : primaryColor,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Icon(
                  isFound
                      ? Icons.check_circle_rounded
                      : (isRejected
                            ? Icons.cancel_rounded
                            : Icons.touch_app_rounded),
                  color: isFound
                      ? AppColors.emerald500
                      : (isRejected ? AppColors.rose500 : primaryColor),
                  size: 22.r,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHighlightedTrackSentence({
    required String sentence,
    required bool isFound,
    required bool isDark,
    required Color accent,
  }) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 14.5.sp,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : AppColors.slate900,
      height: 1.4,
    );
    final open = sentence.indexOf('[ ');
    final close = sentence.indexOf(' ]', open < 0 ? 0 : open);
    if (open < 0 || close < 0) {
      return Text(sentence, softWrap: true, style: baseStyle);
    }
    final slotEnd = close + 2;
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: sentence.substring(0, open)),
          TextSpan(
            text: sentence.substring(open, slotEnd),
            style: baseStyle.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              backgroundColor: accent.withValues(alpha: isFound ? 0.14 : 0.08),
            ),
          ),
          TextSpan(text: sentence.substring(slotEnd)),
        ],
      ),
      softWrap: true,
    );
  }
}

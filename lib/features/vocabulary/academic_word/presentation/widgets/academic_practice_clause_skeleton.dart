import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

/// Mode 2: Clause Skeleton Builder where learners assemble 4 academic phrase chunks.
class AcademicPracticeClauseSkeleton extends StatelessWidget {
  final ClauseSkeletonExercise exercise;
  final Color primaryColor;
  final List<String> shuffledChunks;
  final List<int> assembledIndices;
  final bool hasChecked;
  final bool isCorrect;
  final ValueChanged<int> onAvailableTap;
  final ValueChanged<int> onRemoveAt;
  final VoidCallback? onSpeakSentence;

  const AcademicPracticeClauseSkeleton({
    super.key,
    required this.exercise,
    required this.primaryColor,
    required this.shuffledChunks,
    required this.assembledIndices,
    required this.hasChecked,
    required this.isCorrect,
    required this.onAvailableTap,
    required this.onRemoveAt,
    this.onSpeakSentence,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final usedSet = assembledIndices.toSet();

    var trayBorder = AcademicWordPalette.cardBorder(isDark);
    var trayBg = AcademicWordPalette.cardSurface(isDark);
    if (hasChecked) {
      trayBorder = isCorrect
          ? AcademicWordPalette.validEmerald
          : AcademicWordPalette.flawRose;
      trayBg = trayBorder.withValues(alpha: isDark ? 0.14 : 0.06);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            Text(
              'CLAUSE SKELETON',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: primaryColor,
              ),
            ),
            if (exercise.anchorConnector.isNotEmpty)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  'Anchor: ${exercise.anchorConnector}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 6.h),
        Text(
          exercise.question,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: AcademicWordPalette.primaryText(isDark),
          ),
        ),
        SizedBox(height: 12.h),
        // Sentence Draft Tray
        Container(
          key: const Key('practice_skeleton_tray'),
          width: double.infinity,
          constraints: BoxConstraints(minHeight: 112.h),
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: trayBg,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: trayBorder, width: 1.5),
          ),
          child: assembledIndices.isEmpty
              ? Center(
                  child: Text(
                    'Tap the phrase blocks below in order to build the sentence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w500,
                      color: AcademicWordPalette.secondaryText(isDark),
                    ),
                  ),
                )
              : Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: List.generate(assembledIndices.length, (pos) {
                    final chunkIndex = assembledIndices[pos];
                    final text = shuffledChunks[chunkIndex];
                    final isAnchor =
                        exercise.anchorConnector.isNotEmpty &&
                        text.toLowerCase() ==
                            exercise.anchorConnector.toLowerCase();
                    final canRemove = !(hasChecked && isCorrect);
                    return ScaleButton(
                      key: Key('practice_skeleton_placed_$pos'),
                      debounceDuration: const Duration(milliseconds: 120),
                      onTap: canRemove ? () => onRemoveAt(pos) : null,
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: AcademicWordConstants.minTouchTarget,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: isAnchor
                              ? AcademicWordPalette.infoIndigo.withValues(
                                  alpha: isDark ? 0.22 : 0.12,
                                )
                              : primaryColor.withValues(
                                  alpha: isDark ? 0.24 : 0.13,
                                ),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isAnchor
                                ? AcademicWordPalette.infoIndigo
                                : primaryColor,
                            width: 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${pos + 1}. ',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w800,
                                color: isAnchor
                                    ? AcademicWordPalette.infoIndigo
                                    : primaryColor,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                text,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AcademicWordPalette.primaryText(
                                    isDark,
                                  ),
                                ),
                              ),
                            ),
                            if (canRemove) ...[
                              SizedBox(width: 6.w),
                              Icon(
                                Icons.close_rounded,
                                size: 14.r,
                                color: AcademicWordPalette.secondaryText(
                                  isDark,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ),
        ),
        if (assembledIndices.length == shuffledChunks.length &&
            shuffledChunks.isNotEmpty &&
            onSpeakSentence != null) ...[
          SizedBox(height: 10.h),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Hear assembled sentence aloud',
              child: ScaleButton(
                key: const Key('practice_skeleton_speak_btn'),
                debounceDuration: const Duration(milliseconds: 120),
                onTap: onSpeakSentence,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 18.r,
                        color: primaryColor,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        'Hear Sentence',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w700,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        SizedBox(height: 14.h),
        Text(
          'PHRASE CHUNKS (TAP TO ADD, TAP PLACED BLOCK TO REMOVE):',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: AcademicWordPalette.secondaryText(isDark),
          ),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 10.h,
          children: List.generate(shuffledChunks.length, (i) {
            final isUsed = usedSet.contains(i);
            return ScaleButton(
              key: Key('practice_skeleton_chunk_$i'),
              debounceDuration: const Duration(milliseconds: 120),
              onTap: isUsed ? null : () => onAvailableTap(i),
              child: AnimatedOpacity(
                opacity: isUsed ? 0.35 : 1.0,
                duration: const Duration(milliseconds: 160),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: AcademicWordPalette.cardSurface(isDark),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: isUsed
                          ? AcademicWordPalette.cardBorder(isDark)
                          : primaryColor.withValues(alpha: 0.45),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          shuffledChunks[i],
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w600,
                            color: AcademicWordPalette.primaryText(isDark),
                          ),
                        ),
                      ),
                      Icon(
                        isUsed
                            ? Icons.check_rounded
                            : Icons.add_circle_outline_rounded,
                        color: isUsed
                            ? AcademicWordPalette.secondaryText(isDark)
                            : primaryColor,
                        size: 20.r,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

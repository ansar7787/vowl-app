import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

/// Mode 1: Two-Case Pairing Board contrasting two academic words across real situations.
class AcademicPracticeCasePairing extends StatelessWidget {
  final CasePairingExercise exercise;
  final Color primaryColor;
  final String? activeChip;
  final Map<String, String> assignments;
  final bool hasChecked;
  final bool isCorrect;
  final ValueChanged<String> onChipTap;
  final ValueChanged<String> onScenarioTap;

  const AcademicPracticeCasePairing({
    super.key,
    required this.exercise,
    required this.primaryColor,
    required this.activeChip,
    required this.assignments,
    required this.hasChecked,
    required this.isCorrect,
    required this.onChipTap,
    required this.onScenarioTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assignedSet = assignments.values.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'TWO-CASE PAIRING',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: primaryColor,
          ),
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
        Text(
          '1. TAP A WORD CHIP, THEN TAP ITS MATCHING CASE:',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: AcademicWordPalette.secondaryText(isDark),
          ),
        ),
        SizedBox(height: 8.h),
        Row(
          children: List.generate(exercise.wordChips.length, (i) {
            final chip = exercise.wordChips[i];
            final isSelected = activeChip == chip;
            final isPlaced = assignedSet.contains(chip);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < exercise.wordChips.length - 1 ? 10.w : 0,
                ),
                child: ScaleButton(
                  key: Key('practice_pairing_chip_$chip'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => onChipTap(chip),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: BoxConstraints(
                      minHeight: AcademicWordConstants.minTouchTarget,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primaryColor
                          : (isPlaced
                                ? primaryColor.withValues(
                                    alpha: isDark ? 0.12 : 0.06,
                                  )
                                : AcademicWordPalette.cardSurface(isDark)),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isSelected
                            ? primaryColor
                            : (isPlaced
                                  ? primaryColor.withValues(alpha: 0.45)
                                  : AcademicWordPalette.cardBorder(isDark)),
                        width: isSelected ? 2.0 : 1.3,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        chip,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : (isPlaced
                                    ? primaryColor
                                    : AcademicWordPalette.primaryText(isDark)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: 14.h),
        _ScenarioDropCard(
          cardKey: const Key('practice_pairing_case_A'),
          label: 'CASE A',
          scenarioText: exercise.scenarioA,
          assignedWord: assignments['A'],
          expectedWord: exercise.correctMapping['A'],
          activeChip: activeChip,
          hasChecked: hasChecked,
          primaryColor: primaryColor,
          isDark: isDark,
          onTap: () => onScenarioTap('A'),
        ),
        SizedBox(height: 10.h),
        _ScenarioDropCard(
          cardKey: const Key('practice_pairing_case_B'),
          label: 'CASE B',
          scenarioText: exercise.scenarioB,
          assignedWord: assignments['B'],
          expectedWord: exercise.correctMapping['B'],
          activeChip: activeChip,
          hasChecked: hasChecked,
          primaryColor: primaryColor,
          isDark: isDark,
          onTap: () => onScenarioTap('B'),
        ),
      ],
    );
  }
}

class _ScenarioDropCard extends StatelessWidget {
  final Key cardKey;
  final String label;
  final String scenarioText;
  final String? assignedWord;
  final String? expectedWord;
  final String? activeChip;
  final bool hasChecked;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTap;

  const _ScenarioDropCard({
    required this.cardKey,
    required this.label,
    required this.scenarioText,
    required this.assignedWord,
    required this.expectedWord,
    required this.activeChip,
    required this.hasChecked,
    required this.primaryColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final slotMatches = assignedWord != null && assignedWord == expectedWord;
    final readyTarget = assignedWord == null && activeChip != null;
    var borderColor = assignedWord != null
        ? primaryColor
        : (readyTarget
              ? primaryColor.withValues(alpha: 0.5)
              : AcademicWordPalette.cardBorder(isDark));
    var bgColor = AcademicWordPalette.cardSurface(isDark);

    if (hasChecked) {
      borderColor = slotMatches
          ? AcademicWordPalette.validEmerald
          : AcademicWordPalette.flawRose;
      bgColor = borderColor.withValues(alpha: isDark ? 0.14 : 0.07);
    }

    final pillText =
        assignedWord ?? (readyTarget ? 'Place here' : 'Tap to assign');
    final IconData? pillIcon = hasChecked
        ? (slotMatches ? Icons.check_circle_rounded : Icons.cancel_rounded)
        : (assignedWord != null ? Icons.close_rounded : null);

    return ScaleButton(
      key: cardKey,
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        constraints: BoxConstraints(
          minHeight: AcademicWordConstants.minTouchTarget,
        ),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: primaryColor,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: assignedWord != null
                          ? borderColor.withValues(alpha: isDark ? 0.24 : 0.14)
                          : (readyTarget
                                ? primaryColor.withValues(
                                    alpha: isDark ? 0.14 : 0.08,
                                  )
                                : AcademicWordPalette.cardSubSurface(isDark)),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: assignedWord != null
                            ? borderColor
                            : (readyTarget
                                  ? primaryColor.withValues(alpha: 0.5)
                                  : AcademicWordPalette.cardBorder(isDark)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            pillText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              color: assignedWord != null
                                  ? borderColor
                                  : (readyTarget
                                        ? primaryColor
                                        : AcademicWordPalette.secondaryText(
                                            isDark,
                                          )),
                            ),
                          ),
                        ),
                        if (pillIcon != null) ...[
                          SizedBox(width: 4.w),
                          Icon(pillIcon, size: 13.r, color: borderColor),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              scenarioText,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: AcademicWordPalette.primaryText(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

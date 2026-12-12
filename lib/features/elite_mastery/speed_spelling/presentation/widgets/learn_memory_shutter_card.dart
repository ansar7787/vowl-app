import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/learn_trap_context_cards.dart';

/// Interactive Look-Cover-Flash Memory Shutter and real-world trap card
/// for the Speed Spelling Learn phase.
class LearnMemoryShutterCard extends StatelessWidget {
  final SpeedSpellingLearnItem item;
  final bool isShutterClosed;
  final String? selectedChoice;
  final bool? isShutterCorrect;
  final int shakeCount;
  final VoidCallback onToggleShutter;
  final ValueChanged<String> onAnswerShutter;
  final VoidCallback onPlayContext;

  const LearnMemoryShutterCard({
    super.key,
    required this.item,
    required this.isShutterClosed,
    required this.selectedChoice,
    required this.isShutterCorrect,
    required this.shakeCount,
    required this.onToggleShutter,
    required this.onAnswerShutter,
    required this.onPlayContext,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Sliding Look-Cover-Flash Memory Shutter
        ShakeableWrapper(
          shakeCount: shakeCount,
          offset: 4.0,
          duration: const Duration(milliseconds: 240),
          child: Container(
            key: const Key('learn_memory_shutter_card'),
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(
              context,
              borderAccent: isShutterCorrect == true
                  ? AppColors.emerald500
                  : AppColors.indigo500,
              borderWidth: isShutterCorrect == true ? 1.5 : 1.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isShutterClosed
                          ? Icons.visibility_off_rounded
                          : (isShutterCorrect == true
                                ? Icons.verified_rounded
                                : Icons.visibility_rounded),
                      size: 18.sp,
                      color: isShutterCorrect == true ? emeraldInk : indigoInk,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        isShutterCorrect == true
                            ? 'Memory check passed!'
                            : (isShutterClosed
                                  ? 'Memory Shutter Closed'
                                  : 'Look-Cover-Check'),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: isShutterCorrect == true
                              ? emeraldInk
                              : indigoInk,
                        ),
                      ),
                    ),
                    ScaleButton(
                      key: const Key('learn_shutter_toggle_button'),
                      onTap: onToggleShutter,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.indigo500.withValues(
                            alpha: dark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Text(
                          isShutterClosed ? 'Open & Peek' : 'Cover & Test',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: indigoInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Builder(
                  builder: (context) {
                    final shutterContent = isShutterClosed
                        ? Padding(
                            padding: EdgeInsets.only(top: 12.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 12.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dark
                                        ? AppColors.slate800
                                        : AppColors.slate100,
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 6.w,
                                    runSpacing: 6.h,
                                    children: item.shutterPrompt.focusLetters
                                        .split(' ')
                                        .where((t) => t.isNotEmpty)
                                        .map((token) {
                                          final isBlank = token.contains('_');
                                          return Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 34,
                                              minHeight: 36,
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 8.w,
                                              vertical: 4.h,
                                            ),
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: isBlank
                                                  ? AppColors.indigo500
                                                        .withValues(alpha: 0.16)
                                                  : (dark
                                                        ? AppColors.slate700
                                                        : Colors.white),
                                              borderRadius:
                                                  BorderRadius.circular(8.r),
                                              border: Border.all(
                                                color: isBlank
                                                    ? AppColors.indigo500
                                                    : (dark
                                                          ? AppColors.slate600
                                                          : AppColors.slate300),
                                                width: isBlank ? 1.5 : 1.0,
                                              ),
                                            ),
                                            child: Text(
                                              isBlank
                                                  ? (selectedChoice ?? '?')
                                                  : token,
                                              style: TextStyle(
                                                fontFamily: 'Outfit',
                                                fontSize: 18.sp,
                                                fontWeight: FontWeight.w800,
                                                color: isBlank
                                                    ? indigoInk
                                                    : primaryInk,
                                              ),
                                            ),
                                          );
                                        })
                                        .toList(),
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                Text(
                                  item.shutterPrompt.question,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryInk,
                                    height: 1.35,
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 10.w,
                                  runSpacing: 8.h,
                                  children: item.shutterPrompt.choices.map((c) {
                                    final isPicked = selectedChoice == c;
                                    final isWrongPicked =
                                        isPicked && isShutterCorrect == false;
                                    return ScaleButton(
                                      key: Key('learn_shutter_choice_$c'),
                                      onTap: () => onAnswerShutter(c),
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minWidth: 64,
                                          minHeight: 48,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                          vertical: 10.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isWrongPicked
                                              ? AppColors.rose500.withValues(
                                                  alpha: 0.14,
                                                )
                                              : (dark
                                                    ? AppColors.slate800
                                                    : Colors.white),
                                          borderRadius: BorderRadius.circular(
                                            12.r,
                                          ),
                                          border: Border.all(
                                            color: isWrongPicked
                                                ? AppColors.rose500
                                                : AppColors.indigo500
                                                      .withValues(alpha: 0.45),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          c,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 16.sp,
                                            fontWeight: FontWeight.w700,
                                            color: isWrongPicked
                                                ? roseInk
                                                : primaryInk,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                if (isShutterCorrect == false) ...[
                                  SizedBox(height: 8.h),
                                  Text(
                                    'Not quite — tap "Open & Peek" anytime to double-check!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      color: amberInk,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                        : Padding(
                            padding: EdgeInsets.only(top: 6.h),
                            child: Text(
                              isShutterCorrect == true
                                  ? 'Locked in: "${item.shutterPrompt.answer}" completes ${item.word}.'
                                  : 'Tap "Cover & Test" to hide the word and check your recall.',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                color: isShutterCorrect == true
                                    ? emeraldInk
                                    : mutedInk,
                              ),
                            ),
                          );
                    if (reduceMotion) return shutterContent;
                    return AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: shutterContent,
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        LearnTrapContextCards(item: item, onPlayContext: onPlayContext),
      ],
    );
  }
}

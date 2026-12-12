import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice-phase 2-pass sentence strip with a horizontal Tempo Sweep Ribbon,
/// disappearing weak words in Pass 2, Peek support, and spoken phonetic cues.
class AccentShadowingPacingStrip extends StatelessWidget {
  final List<String> words;
  final Set<int> anchorIndices;
  final Set<int> matchedWordIndices;
  final int passNumber; // 1 = Tempo Sweep Along, 2 = Fading Memory Shadow
  final double
  sweepProgress; // 0.0..1.0 across words during Pass 1 playback/sweep
  final bool isSweepActive;
  final bool isPeekActive;
  final String spokenCues;
  final String ipa;
  final String scenario;
  final String cefr;
  final String intonationTone;
  final bool hasSpokenAttempt;
  final VoidCallback onTogglePeek;
  final ValueChanged<String>? onWordTap;

  const AccentShadowingPacingStrip({
    super.key,
    required this.words,
    required this.anchorIndices,
    required this.matchedWordIndices,
    required this.passNumber,
    required this.sweepProgress,
    required this.isSweepActive,
    required this.isPeekActive,
    required this.spokenCues,
    required this.ipa,
    required this.scenario,
    this.cefr = '',
    this.intonationTone = 'fall',
    this.hasSpokenAttempt = false,
    required this.onTogglePeek,
    this.onWordTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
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

    final isPass2 = passNumber >= 2;
    final activeSweepWord = words.isEmpty
        ? -1
        : (sweepProgress * words.length).floor().clamp(0, words.length - 1);

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: isPass2 ? AppColors.amber500 : AppColors.indigo500,
        borderWidth: 1.5,
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pass & Scenario pills
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                key: const Key('practice_pass_badge'),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: (isPass2 ? AppColors.amber500 : AppColors.indigo500)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  isPass2
                      ? 'PASS 2 OF 2 • MEMORY ECHO'
                      : 'PASS 1 OF 2 • TEMPO SWEEP',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: isPass2 ? amberInk : indigoInk,
                  ),
                ),
              ),
              if (cefr.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.emerald500.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    cefr,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: emeraldInk,
                    ),
                  ),
                ),
              if (scenario.isNotEmpty)
                Text(
                  scenario,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: secondaryInk,
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),

          // Horizontal Tempo Sweep Ribbon + Pass Progress Dots
          Row(
            children: [
              PassStepDot(
                active: true,
                done: isPass2,
                color: AppColors.indigo500,
                label: '1 Sweep',
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6.r),
                  child: LinearProgressIndicator(
                    value: isSweepActive ? sweepProgress.clamp(0.0, 1.0) : 0.0,
                    minHeight: 6.h,
                    backgroundColor: dark
                        ? AppColors.slate800
                        : AppColors.slate200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isPass2 ? AppColors.amber500 : AppColors.indigo500,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              PassStepDot(
                active: isPass2,
                done: false,
                color: AppColors.amber500,
                label: '2 Echo',
              ),
            ],
          ),
          SizedBox(height: 14.h),

          // Sentence words: Pass 1 highlights sweeping tempo; Pass 2 fades non-anchor words
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8.w,
            runSpacing: 8.h,
            children: List.generate(words.length, (i) {
              final word = words[i];
              final isAnchor = anchorIndices.contains(i);
              final isMatched = matchedWordIndices.contains(i);
              final isSweepingHere = isSweepActive && i == activeSweepWord;
              final hideInPass2 =
                  isPass2 && !isAnchor && !isMatched && !isPeekActive;

              final displayWord = hideInPass2
                  ? '•' *
                        word
                            .replaceAll(RegExp(r'[^A-Za-z]'), '')
                            .length
                            .clamp(2, 6)
                  : word;

              final chip = AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isMatched
                      ? AppColors.emerald500.withValues(
                          alpha: dark ? 0.22 : 0.14,
                        )
                      : (isSweepingHere
                            ? AppColors.indigo500.withValues(
                                alpha: dark ? 0.25 : 0.15,
                              )
                            : (hideInPass2
                                  ? (dark
                                        ? AppColors.slate800
                                        : AppColors.slate100)
                                  : Colors.transparent)),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: isMatched
                        ? AppColors.emerald500
                        : (isSweepingHere
                              ? AppColors.indigo500
                              : (hasSpokenAttempt && !hideInPass2
                                    ? AppColors.amber500
                                    : (isAnchor
                                          ? AppColors.amber500.withValues(
                                              alpha: 0.45,
                                            )
                                          : (dark
                                                ? AppColors.slate700
                                                : AppColors.slate300)))),
                    width: isAnchor || isMatched || isSweepingHere ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  displayWord,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: isAnchor ? 19.sp : 17.sp,
                    fontWeight: isAnchor ? FontWeight.w800 : FontWeight.w600,
                    color: isMatched
                        ? emeraldInk
                        : (hideInPass2 ? secondaryInk : primaryInk),
                  ),
                ),
              );
              if (hideInPass2 || onWordTap == null) return chip;
              return Semantics(
                button: true,
                label: 'Hear word $word',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10.r),
                  onTap: () => onWordTap!(word),
                  child: chip,
                ),
              );
            }),
          ),
          SizedBox(height: 10.h),
          ShadowMelodyCurve(
            wordCount: words.length,
            anchorIndices: anchorIndices,
            intonationTone: intonationTone,
            progress: isSweepActive
                ? sweepProgress
                : (words.isEmpty
                      ? 0.0
                      : matchedWordIndices.length / words.length),
            accentColor: isPass2 ? AppColors.amber500 : AppColors.indigo500,
          ),
          SizedBox(height: 12.h),

          // Spoken Phonetic Cue & Pass-2 Peek Control
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: ElitePhaseHelper.subCardColor(context),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: ElitePhaseHelper.subCardBorderColor(context),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SPOKEN RHYTHM GUIDE ($ipa)',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: secondaryInk,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  spokenCues,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: primaryInk,
                  ),
                ),
              ],
            ),
          ),

          if (isPass2) ...[
            SizedBox(height: 10.h),
            Align(
              alignment: Alignment.center,
              child: ScaleButton(
                key: const Key('practice_peek_button'),
                onTap: onTogglePeek,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPeekActive
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 16.sp,
                          color: amberInk,
                        ),
                        SizedBox(width: 6.w),
                        Flexible(
                          child: Text(
                            isPeekActive
                                ? context.tr(
                                    'games.accent_shadowing_hide_peek',
                                    fallback: 'Hide light words again',
                                  )
                                : context.tr(
                                    'games.accent_shadowing_show_peek',
                                    fallback: 'Peek hidden words',
                                  ),
                            softWrap: true,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: amberInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

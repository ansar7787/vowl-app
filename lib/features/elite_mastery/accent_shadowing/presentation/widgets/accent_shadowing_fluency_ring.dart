import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_combo_header.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';

/// Radial 0–100% Live Fluency Ring & target phrase stage for Mastery.
///
/// Distinct from Practice: no 0.75x slow toggle, no chunk cards, and no phonetic
/// cheat-sheet. Levels 4+ subtly dim non-anchor filler words so learners shadow
/// by ear at native pace.
class AccentShadowingFluencyRing extends StatelessWidget {
  final List<String> words;
  final Set<int> anchorIndices;
  final Set<int> matchedWordIndices;
  final double fluency; // 0.0..1.0
  final String paceLabel;
  final String intonationTone; // 'fall' | 'rise' | 'fall-rise'
  final String usageContext;
  final String shadowingFocus;
  final bool showFocus;
  final bool dimWeakWords;
  final bool isListening;
  final bool isPlayingAudio;
  final bool isAnswered;
  final bool? isCorrect;
  final bool isDark;
  final Color primaryColor;
  final VoidCallback onListenTap;
  final bool hasAttempt;

  const AccentShadowingFluencyRing({
    super.key,
    required this.words,
    required this.anchorIndices,
    required this.matchedWordIndices,
    required this.fluency,
    required this.paceLabel,
    required this.intonationTone,
    required this.usageContext,
    this.shadowingFocus = '',
    this.showFocus = false,
    required this.dimWeakWords,
    required this.isListening,
    required this.isPlayingAudio,
    required this.isAnswered,
    this.isCorrect,
    required this.isDark,
    required this.primaryColor,
    required this.onListenTap,
    this.hasAttempt = false,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final percent = (fluency * 100).round().clamp(0, 100);
    final ringColor = isAnswered
        ? (isCorrect == true ? AppColors.emerald500 : AppColors.rose500)
        : (fluency >= 0.72 ? AppColors.emerald500 : primaryColor);

    final (IconData toneIcon, String toneText) = switch (intonationTone) {
      'rise' => (
        Icons.trending_up_rounded,
        context.tr(
          'games.accent_shadowing_tone_rise',
          fallback: 'Rising Finish',
        ),
      ),
      'fall-rise' => (
        Icons.waves_rounded,
        context.tr(
          'games.accent_shadowing_tone_lift',
          fallback: 'Lift & Settle',
        ),
      ),
      _ => (
        Icons.trending_down_rounded,
        context.tr(
          'games.accent_shadowing_tone_fall',
          fallback: 'Falling Finish',
        ),
      ),
    };

    final ringSide = math.max(96.0, 102.r);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isAnswered
              ? ringColor
              : (isListening
                    ? AppColors.rose500
                    : primaryColor.withValues(alpha: isDark ? 0.35 : 0.22)),
          width: isAnswered || isListening ? 2 : 1.5,
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // Top context + intonation chips
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            alignment: WrapAlignment.center,
            children: [
              if (usageContext.isNotEmpty)
                ShadowingInfoPill(
                  icon: Icons.work_outline_rounded,
                  label: usageContext,
                  color: primaryColor,
                  isDark: isDark,
                ),
              ShadowingInfoPill(
                icon: toneIcon,
                label: toneText,
                color: AppColors.amber500,
                isDark: isDark,
              ),
              if (isListening)
                ShadowingInfoPill(
                  icon: Icons.graphic_eq_rounded,
                  label: context.tr(
                    'games.accent_shadowing_live_mic',
                    fallback: 'LIVE MIC',
                  ),
                  color: AppColors.rose500,
                  isDark: isDark,
                )
              else
                ShadowingInfoPill(
                  icon: Icons.check_circle_outline_rounded,
                  label: '${matchedWordIndices.length}/${words.length} WORDS',
                  color: AppColors.emerald500,
                  isDark: isDark,
                ),
            ],
          ),
          SizedBox(height: 16.h),

          // Radial Fluency Ring + Native Speaker Trigger
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 18.w,
            runSpacing: 12.h,
            children: [
              Semantics(
                liveRegion: true,
                label:
                    'Fluency $percent percent, ${matchedWordIndices.length} of ${words.length} words locked',
                child: RepaintBoundary(
                  child: SizedBox(
                    width: ringSide,
                    height: ringSide,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: fluency.clamp(0.0, 1.0),
                      ),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      builder: (context, value, _) {
                        return CustomPaint(
                          painter: FluencyArcPainter(
                            progress: value,
                            activeColor: ringColor,
                            trackColor: isDark
                                ? AppColors.slate800
                                : AppColors.slate200,
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$percent%',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 20.sp,
                                        fontWeight: FontWeight.w900,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.slate900,
                                      ),
                                    ),
                                    Text(
                                      paceLabel,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w700,
                                        color: ringColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              ScaleButton(
                key: const Key('accent_shadowing_listen_button'),
                onTap: onListenTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: isPlayingAudio
                          ? primaryColor
                          : primaryColor.withValues(
                              alpha: isDark ? 0.18 : 0.10,
                            ),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.volume_up_rounded,
                          color: isPlayingAudio ? Colors.white : primaryColor,
                          size: 24.r,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          context.tr(
                            'games.accent_shadowing_native_cue',
                            fallback: 'Native Cue',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: isPlayingAudio
                                ? Colors.white
                                : (isDark ? Colors.white : AppColors.slate900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // Target Phrase Words (live green locks + subtle weak-word dimming at L4+)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7.w,
            runSpacing: 7.h,
            children: List.generate(words.length, (i) {
              final matched = matchedWordIndices.contains(i);
              final isAnchor = anchorIndices.contains(i);
              final fadeFiller =
                  dimWeakWords && !isAnchor && !matched && !isAnswered;

              final wordColor = matched
                  ? AppColors.emerald500
                  : (isDark ? Colors.white : AppColors.slate900);

              Widget chip = AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: fadeFiller ? 0.48 : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: matched
                        ? AppColors.emerald500.withValues(
                            alpha: isDark ? 0.22 : 0.14,
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8.r),
                    border: isAnchor && !matched
                        ? Border(
                            bottom: BorderSide(
                              color:
                                  (hasAttempt
                                          ? AppColors.amber500
                                          : primaryColor)
                                      .withValues(alpha: 0.8),
                              width: 2,
                            ),
                          )
                        : (hasAttempt && !matched
                              ? Border(
                                  bottom: BorderSide(
                                    color: AppColors.amber500.withValues(
                                      alpha: 0.75,
                                    ),
                                    width: 1.5,
                                  ),
                                )
                              : null),
                  ),
                  child: Text(
                    words[i],
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: isAnchor ? 21.sp : 19.sp,
                      fontWeight: isAnchor ? FontWeight.w800 : FontWeight.w600,
                      color: wordColor,
                      height: 1.3,
                    ),
                  ),
                ),
              );

              if (!reduceMotion && matched) {
                chip = chip.animate().scale(
                  begin: const Offset(0.95, 0.95),
                  end: const Offset(1.0, 1.0),
                  duration: 180.ms,
                );
              }
              return chip;
            }),
          ),
          SizedBox(height: 10.h),
          ShadowMelodyCurve(
            wordCount: words.length,
            anchorIndices: anchorIndices,
            intonationTone: intonationTone,
            progress: isPlayingAudio ? 1.0 : fluency,
            accentColor: ringColor,
          ),
          if (showFocus && shadowingFocus.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                shadowingFocus,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : AppColors.slate800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

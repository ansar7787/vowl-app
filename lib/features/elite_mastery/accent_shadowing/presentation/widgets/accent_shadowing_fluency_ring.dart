import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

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
  final bool dimWeakWords;
  final bool isListening;
  final bool isPlayingAudio;
  final bool isAnswered;
  final bool? isCorrect;
  final bool isDark;
  final Color primaryColor;
  final VoidCallback onListenTap;

  const AccentShadowingFluencyRing({
    super.key,
    required this.words,
    required this.anchorIndices,
    required this.matchedWordIndices,
    required this.fluency,
    required this.paceLabel,
    required this.intonationTone,
    required this.usageContext,
    required this.dimWeakWords,
    required this.isListening,
    required this.isPlayingAudio,
    required this.isAnswered,
    this.isCorrect,
    required this.isDark,
    required this.primaryColor,
    required this.onListenTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final percent = (fluency * 100).round().clamp(0, 100);
    final ringColor = isAnswered
        ? (isCorrect == true ? AppColors.emerald500 : AppColors.rose500)
        : (fluency >= 0.72 ? AppColors.emerald500 : primaryColor);

    final (IconData toneIcon, String toneText) = switch (intonationTone) {
      'rise' => (Icons.trending_up_rounded, 'Rising Finish'),
      'fall-rise' => (Icons.waves_rounded, 'Lift & Settle'),
      _ => (Icons.trending_down_rounded, 'Falling Finish'),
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
                _InfoPill(
                  icon: Icons.work_outline_rounded,
                  label: usageContext,
                  color: primaryColor,
                  isDark: isDark,
                ),
              _InfoPill(
                icon: toneIcon,
                label: toneText,
                color: AppColors.amber500,
                isDark: isDark,
              ),
              if (isListening)
                _InfoPill(
                  icon: Icons.graphic_eq_rounded,
                  label: 'LIVE MIC',
                  color: AppColors.rose500,
                  isDark: isDark,
                )
              else
                _InfoPill(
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
                          painter: _FluencyArcPainter(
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
                          'Native Cue',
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
                              color: primaryColor.withValues(alpha: 0.7),
                              width: 2,
                            ),
                          )
                        : null,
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
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.sp, color: color),
          SizedBox(width: 5.w),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : AppColors.slate800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FluencyArcPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _FluencyArcPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    const strokeWidth = 8.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FluencyArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

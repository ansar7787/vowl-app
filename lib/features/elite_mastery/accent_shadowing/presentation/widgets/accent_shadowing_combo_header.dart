import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';

/// Mastery top bar uniting [SpeedChallengeTimer], CEFR/pace tier badge,
/// and a live combo streak flame badge (`2x`, `3x`).
class AccentShadowingComboHeader extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState> timerKey;
  final int durationSeconds;
  final int comboCount;
  final String tierLabel;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTimeUp;

  const AccentShadowingComboHeader({
    super.key,
    required this.timerKey,
    required this.durationSeconds,
    required this.comboCount,
    required this.tierLabel,
    required this.primaryColor,
    required this.isDark,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final showCombo = comboCount >= 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: primaryColor.withValues(alpha: 0.35)),
              ),
              child: Text(
                tierLabel.isNotEmpty ? tierLabel : 'Native Speed Trial',
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            if (showCombo) _buildComboPill(reduceMotion),
          ],
        ),
        SizedBox(height: 10.h),
        SpeedChallengeTimer(
          key: timerKey,
          durationSeconds: durationSeconds,
          primaryColor: primaryColor,
          onTimeUp: onTimeUp,
        ),
      ],
    );
  }

  Widget _buildComboPill(bool reduceMotion) {
    final pill = Container(
      key: const Key('mastery_combo_badge'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: isDark ? 0.22 : 0.15),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 14.sp,
            color: AppColors.amber500,
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              '${comboCount}x STREAK',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w900,
                color: isDark ? AppColors.amber400 : AppColors.amber600,
              ),
            ),
          ),
        ],
      ),
    );

    if (reduceMotion) return pill;
    return pill
        .animate(key: ValueKey(comboCount))
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          duration: 200.ms,
        );
  }
}

/// Compact contextual pill used inside the Mastery stage header.
class ShadowingInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  const ShadowingInfoPill({
    super.key,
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

/// Draws the animated 0–100% live radial fluency ring.
class FluencyArcPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  FluencyArcPainter({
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
  bool shouldRepaint(covariant FluencyArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Quiet/headphones Record & Compare fallback used inside Mastery RushPad.
class MasteryCompareFallback extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final double speedMultiplier;
  final bool isDark;
  final Color primaryColor;
  final bool isAnswered;
  final VoidCallback onPassed;
  final VoidCallback onNeedsPractice;

  const MasteryCompareFallback({
    super.key,
    required this.controller,
    required this.targetWords,
    required this.speedMultiplier,
    required this.isDark,
    required this.primaryColor,
    required this.isAnswered,
    required this.onPassed,
    required this.onNeedsPractice,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.isRecording,
        controller.hasRecording,
        controller.isPlayingBack,
        controller.statusMessage,
      ]),
      builder: (context, _) {
        final recording = controller.isRecording.value;
        final hasRec = controller.hasRecording.value;
        final playing = controller.isPlayingBack.value;
        final msg = controller.statusMessage.value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScaleButton(
              key: const Key('mastery_record_button'),
              onTap: isAnswered
                  ? null
                  : () {
                      if (recording) {
                        controller.stopRecordingForCompare();
                      } else {
                        controller.startRecordingForCompare();
                      }
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: 12.h,
                    horizontal: 14.w,
                  ),
                  decoration: BoxDecoration(
                    color: recording ? AppColors.rose500 : primaryColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        recording
                            ? Icons.stop_rounded
                            : Icons.fiber_manual_record_rounded,
                        color: Colors.white,
                        size: 18.sp,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          recording
                              ? context.tr(
                                  'games.accent_shadowing_stop_recording',
                                  fallback: 'Stop Recording',
                                )
                              : context.tr(
                                  'games.accent_shadowing_record_compare',
                                  fallback: 'Record & Compare',
                                ),
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (recording) ...[
              SizedBox(height: 8.h),
              ShadowVoiceLevelBars(
                soundLevel: controller.soundLevel,
                active: true,
                color: AppColors.rose500,
              ),
            ],
            if (hasRec) ...[
              SizedBox(height: 10.h),
              OutlinedButton.icon(
                key: const Key('mastery_compare_play_button'),
                onPressed: playing || isAnswered
                    ? null
                    : () => controller.playComparison(
                        targetText: targetWords.join(' '),
                        speedMultiplier: speedMultiplier,
                      ),
                icon: const Icon(Icons.compare_arrows_rounded),
                label: const Text('Play Native vs. You'),
              ),
            ],
            if (msg != null) ...[
              SizedBox(height: 8.h),
              Text(
                msg,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  color: isDark ? AppColors.amber400 : AppColors.amber600,
                ),
              ),
            ],
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('mastery_needs_work_button'),
                    onPressed: isAnswered ? null : onNeedsPractice,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.rose500,
                      side: const BorderSide(color: AppColors.rose500),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      context.tr(
                        'games.accent_shadowing_needs_work',
                        fallback: 'Needs Work',
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: ElevatedButton(
                    key: const Key('mastery_nailed_it_button'),
                    onPressed: isAnswered ? null : onPassed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald500,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      context.tr(
                        'games.accent_shadowing_nailed_it',
                        fallback: 'Nailed It',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';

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
    final goldInk = isDark
        ? AppColors.amber400
        : CategoryColors.eliteMasteryDark;

    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.isRecording,
        controller.hasRecording,
        controller.hasPlayedComparison,
        controller.isPlayingBack,
        controller.playingLabel,
        controller.recordedContour,
        controller.statusMessage,
      ]),
      builder: (context, _) {
        final recording = controller.isRecording.value;
        final hasRec = controller.hasRecording.value;
        final hasPlayed = controller.hasPlayedComparison.value;
        final playing = controller.isPlayingBack.value;
        final who = controller.playingLabel.value;
        final contour = controller.recordedContour.value;
        final msg = controller.statusMessage.value;

        final recLabel = recording
            ? context.tr(
                'games.accent_shadowing_stop_recording',
                fallback: 'Stop Recording',
              )
            : context.tr(
                'games.accent_shadowing_record_compare',
                fallback: 'Record & Compare',
              );
        const fgColor = Colors.white;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScaleButton(
              key: const Key('mastery_record_button'),
              onTap: isAnswered
                  ? null
                  : (recording
                        ? controller.stopRecordingForCompare
                        : controller.startRecordingForCompare),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    vertical: 12.h,
                    horizontal: 14.w,
                  ),
                  decoration: BoxDecoration(
                    color: recording
                        ? AppColors.rose500
                        : CategoryColors.eliteMastery,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        recording
                            ? Icons.stop_rounded
                            : Icons.fiber_manual_record_rounded,
                        color: fgColor,
                        size: 18.sp,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          recLabel,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: fgColor,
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
              UserAcousticContourBar(contour: contour, isDark: isDark),
              SizedBox(height: 8.h),
              OutlinedButton.icon(
                key: const Key('mastery_compare_play_button'),
                onPressed: playing || isAnswered
                    ? null
                    : () => controller.playComparison(
                        targetText: targetWords.join(' '),
                        speedMultiplier: speedMultiplier,
                      ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: goldInk,
                  side: BorderSide(
                    color: CategoryColors.eliteMastery.withValues(alpha: 0.55),
                  ),
                  minimumSize: const Size.fromHeight(48),
                  textStyle: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: Icon(Icons.compare_arrows_rounded, size: 18.sp),
                label: Text(
                  playing
                      ? (who == 'user'
                            ? 'Playing your voice...'
                            : 'Playing example...')
                      : 'Listen & Compare',
                  softWrap: true,
                  textAlign: TextAlign.center,
                ),
              ),
              if (!hasPlayed) ...[
                SizedBox(height: 6.h),
                Text(
                  'Tap Listen & Compare first before grading.',
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    color: goldInk,
                  ),
                ),
              ],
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
                  color: goldInk,
                ),
              ),
            ],
            SizedBox(height: 10.h),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('mastery_needs_work_button'),
                      onPressed: isAnswered ? null : onNeedsPractice,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.rose500,
                        side: const BorderSide(color: AppColors.rose500),
                        minimumSize: const Size.fromHeight(48),
                        textStyle: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(
                        context.tr(
                          'games.accent_shadowing_needs_work',
                          fallback: 'Try Again',
                        ),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('mastery_nailed_it_button'),
                      onPressed: (isAnswered || !(hasRec && hasPlayed))
                          ? null
                          : onPassed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald500,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        textStyle: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(
                        context.tr(
                          'games.accent_shadowing_nailed_it',
                          fallback: 'Sounds Good',
                        ),
                        softWrap: true,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 20-bar recorded amplitude contour + delivery balance cue shown in Compare view.
class UserAcousticContourBar extends StatelessWidget {
  final AcousticContourSummary contour;
  final bool isDark;

  const UserAcousticContourBar({
    super.key,
    required this.contour,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (contour.bins.isEmpty) return const SizedBox.shrink();
    final muted = isDark ? AppColors.slate300 : AppColors.slate600;
    final status = contour.pauseCount > 0
        ? '${contour.pauseCount} pause(s) — keep breath flowing'
        : (contour.isFlatMonotone
              ? 'Steady volume — punch key words more'
              : 'Smooth rhythm contrast');
    final barColor = contour.pauseCount > 0
        ? (isDark ? AppColors.amber400 : CategoryColors.eliteMasteryDark)
        : AppColors.emerald500;

    return Container(
      key: const Key('user_acoustic_contour'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : AppColors.slate100,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, size: 14.sp, color: barColor),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Your voice: $status',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          SizedBox(
            height: 20.h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(contour.bins.length, (i) {
                final v = contour.bins[i].clamp(0.10, 1.0);
                return Expanded(
                  child: Container(
                    height: (20 * v).h,
                    margin: EdgeInsets.symmetric(horizontal: 1.w),
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: 0.35 + (0.65 * v)),
                      borderRadius: BorderRadius.circular(3.r),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice-mode A/B Compare Voice recorder fallback panel.
class AccentShadowingComparePanel extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final String targetPhrase;
  final double speedMultiplier;
  final VoidCallback onConfirmClear;

  const AccentShadowingComparePanel({
    super.key,
    required this.controller,
    required this.targetPhrase,
    required this.speedMultiplier,
    required this.onConfirmClear,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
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
              key: const Key('practice_record_button'),
              onTap: () {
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
                    color: recording ? AppColors.rose500 : AppColors.indigo500,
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
                      Text(
                        recording
                            ? context.tr(
                                'games.accent_shadowing_stop_recording',
                                fallback: 'Stop Recording',
                              )
                            : context.tr(
                                'games.accent_shadowing_record_yourself',
                                fallback: 'Record Yourself',
                              ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasRec) ...[
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('practice_compare_play_button'),
                      onPressed: playing
                          ? null
                          : () => controller.playComparison(
                              targetText: targetPhrase,
                              speedMultiplier: speedMultiplier,
                            ),
                      icon: const Icon(Icons.compare_arrows_rounded),
                      label: Text(
                        context.tr(
                          'games.accent_shadowing_compare',
                          fallback: 'Compare',
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('practice_manual_pass_button'),
                      onPressed: onConfirmClear,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emerald500,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        context.tr(
                          'games.accent_shadowing_sounds_good',
                          fallback: 'Sounds Good',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              SizedBox(height: 8.h),
              TextButton(
                key: const Key('practice_quiet_skip_button'),
                onPressed: onConfirmClear,
                child: Text(
                  msg ?? 'Practice silently & mark pass complete',
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    color: secondaryInk,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Summary card shown after Pass 2 clears in Practice phase.
class PracticeRhythmSummaryCard extends StatelessWidget {
  final String targetPhrase;
  final String explanation;

  const PracticeRhythmSummaryCard({
    super.key,
    required this.targetPhrase,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );
    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: Container(
        key: const Key('practice_explanation_card'),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16.sp,
                  color: emeraldInk,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    'RHYTHM LOCKED IN',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: emeraldInk,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            if (explanation.isNotEmpty) ...[
              SizedBox(height: 6.h),
              Text(
                explanation,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  color: ElitePhaseHelper.primaryInk(context),
                  height: 1.45,
                ),
              ),
            ],
            ElitePhaseHelper.buildTranslateBar(
              context,
              text: targetPhrase,
              accentColor: emeraldInk,
            ),
          ],
        ),
      ),
    );
  }
}

/// Practice top row combining Hear & Sweep playback with the 0.75x/1.0x speed toggle.
class PracticeTempoControlBar extends StatelessWidget {
  final bool isSlowSpeed;
  final VoidCallback onPlayTempo;
  final VoidCallback onToggleSpeed;

  const PracticeTempoControlBar({
    super.key,
    required this.isSlowSpeed,
    required this.onPlayTempo,
    required this.onToggleSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );

    return Row(
      children: [
        Expanded(
          child: ScaleButton(
            key: const Key('practice_audio_button'),
            onTap: onPlayTempo,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.indigo500.withValues(
                    alpha: dark ? 0.18 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.indigo500.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 20.sp,
                      color: indigoInk,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        context.tr(
                          'games.accent_shadowing_hear_sweep',
                          fallback: 'Hear & Sweep',
                        ),
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: indigoInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),
        ScaleButton(
          key: const Key('practice_speed_toggle'),
          onTap: onToggleSpeed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 92),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: isSlowSpeed
                    ? AppColors.amber500.withValues(alpha: 0.16)
                    : (dark ? AppColors.slate800 : AppColors.slate100),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: isSlowSpeed
                      ? AppColors.amber500.withValues(alpha: 0.5)
                      : (dark ? AppColors.slate700 : AppColors.slate300),
                ),
              ),
              child: Center(
                child: Text(
                  isSlowSpeed
                      ? context.tr(
                          'games.accent_shadowing_speed_slow',
                          fallback: '0.75x Slow',
                        )
                      : context.tr(
                          'games.accent_shadowing_speed_normal',
                          fallback: '1.0x Normal',
                        ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: isSlowSpeed ? amberInk : primaryInk,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

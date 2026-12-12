import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_mastery_compare.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_quiet_rhythm_quiz.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice-mode A/B Compare Voice recorder & quiet stress-tap fallback panel.
class AccentShadowingComparePanel extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final Set<int> anchorIndices;
  final double speedMultiplier;
  final VoidCallback onConfirmClear;

  const AccentShadowingComparePanel({
    super.key,
    required this.controller,
    required this.targetWords,
    required this.anchorIndices,
    required this.speedMultiplier,
    required this.onConfirmClear,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.isRecording,
        controller.hasRecording,
        controller.isPlayingBack,
        controller.playingLabel,
        controller.recordedContour,
        controller.statusMessage,
      ]),
      builder: (context, _) {
        final recording = controller.isRecording.value;
        final hasRec = controller.hasRecording.value;
        final playing = controller.isPlayingBack.value;
        final who = controller.playingLabel.value;
        final contour = controller.recordedContour.value;
        final msg = controller.statusMessage.value;
        final phrase = targetWords.join(' ');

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
                                  'games.accent_shadowing_record_yourself',
                                  fallback: 'Record Yourself',
                                ),
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasRec) ...[
              SizedBox(height: 10.h),
              UserAcousticContourBar(contour: contour, isDark: dark),
              SizedBox(height: 8.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('practice_compare_play_button'),
                        onPressed: playing
                            ? null
                            : () => controller.playComparison(
                                targetText: phrase,
                                speedMultiplier: speedMultiplier,
                              ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: goldInk,
                          side: BorderSide(
                            color: CategoryColors.eliteMastery.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          minimumSize: const Size.fromHeight(48),
                          textStyle: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        icon: Icon(Icons.compare_arrows_rounded, size: 18.sp),
                        label: Text(
                          playing
                              ? (who == 'user'
                                    ? 'Playing you...'
                                    : 'Playing example...')
                              : context.tr(
                                  'games.accent_shadowing_compare',
                                  fallback: 'Compare',
                                ),
                          softWrap: true,
                          textAlign: TextAlign.center,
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
                          minimumSize: const Size.fromHeight(48),
                          textStyle: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        icon: Icon(Icons.check_rounded, size: 18.sp),
                        label: Text(
                          context.tr(
                            'games.accent_shadowing_sounds_good',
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
            ] else ...[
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
              QuietStressTapQuiz(
                words: targetWords,
                anchorIndices: anchorIndices,
                onPassed: onConfirmClear,
              ),
            ],
          ],
        );
      },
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
    final goldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ScaleButton(
              key: const Key('practice_audio_button'),
              onTap: onPlayTempo,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: CategoryColors.eliteMastery.withValues(
                      alpha: dark ? 0.16 : 0.10,
                    ),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: CategoryColors.eliteMastery.withValues(
                        alpha: 0.35,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_arrow_rounded,
                        size: 18.sp,
                        color: goldInk,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'games.accent_shadowing_hear_sweep',
                            fallback: 'Listen',
                          ),
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: goldInk,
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
          Expanded(
            child: ScaleButton(
              key: const Key('practice_speed_toggle'),
              onTap: onToggleSpeed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isSlowSpeed
                        ? CategoryColors.eliteMastery.withValues(alpha: 0.16)
                        : (dark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSlowSpeed
                          ? CategoryColors.eliteMastery.withValues(alpha: 0.45)
                          : (dark ? AppColors.slate700 : AppColors.slate300),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      isSlowSpeed
                          ? context.tr(
                              'games.accent_shadowing_speed_slow',
                              fallback: 'Slow (0.75x)',
                            )
                          : context.tr(
                              'games.accent_shadowing_speed_normal',
                              fallback: 'Normal (1.0x)',
                            ),
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: isSlowSpeed ? goldInk : primaryInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

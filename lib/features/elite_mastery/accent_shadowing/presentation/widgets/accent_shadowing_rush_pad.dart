import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';

/// Mastery-only live rush voice pad with compact Quiet/Compare fallback.
class AccentShadowingRushPad extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final double speedMultiplier;
  final bool isDark;
  final Color primaryColor;
  final bool isAnswered;
  final VoidCallback onPassed;
  final VoidCallback onNeedsPractice;

  const AccentShadowingRushPad({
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
    final textPrimary = isDark ? Colors.white : AppColors.slate900;
    final textMuted = isDark ? AppColors.slate300 : AppColors.slate600;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.30 : 0.18),
        ),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: controller.isQuietCompareMode,
        builder: (context, compareMode, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compareMode)
                _buildLiveRushMic(textPrimary, textMuted)
              else
                _buildCompareFallback(textPrimary, textMuted),
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  key: const Key('mastery_mode_switch'),
                  onPressed: isAnswered
                      ? null
                      : () => controller.toggleCompareMode(!compareMode),
                  child: Text(
                    compareMode
                        ? context.tr(
                            'games.accent_shadowing_back_live_mic',
                            fallback: 'Back to Live Mic Shadow',
                          )
                        : context.tr(
                            'games.accent_shadowing_quiet_mode',
                            fallback: 'Quiet / Record & Compare Mode',
                          ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: textMuted,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLiveRushMic(Color textPrimary, Color textMuted) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.isListening,
        controller.spokenText,
        controller.statusMessage,
      ]),
      builder: (context, _) {
        final listening = controller.isListening.value;
        final spoken = controller.spokenText.value;
        final msg = controller.statusMessage.value;

        return Column(
          children: [
            ScaleButton(
              key: const Key('mastery_mic_button'),
              onTap: isAnswered
                  ? null
                  : () {
                      if (listening) {
                        controller.stopListening();
                      } else {
                        controller.startLiveShadowing(
                          targetWords: targetWords,
                          passThreshold: 0.74,
                          onPassed: onPassed,
                        );
                      }
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: 15.h,
                    horizontal: 16.w,
                  ),
                  decoration: BoxDecoration(
                    color: listening ? AppColors.rose500 : primaryColor,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        listening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 22.sp,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          listening
                              ? context.tr(
                                  'games.accent_shadowing_stop_shadow',
                                  fallback: 'Shadowing Live... Tap to Stop',
                                )
                              : context.tr(
                                  'games.accent_shadowing_shadow_now',
                                  fallback: 'Shadow Now',
                                ),
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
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
            if (listening) ...[
              SizedBox(height: 8.h),
              ShadowVoiceLevelBars(
                soundLevel: controller.soundLevel,
                active: true,
                color: AppColors.rose500,
              ),
            ],
            if (spoken.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Text(
                'Heard: "$spoken"',
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
            ] else if (msg != null) ...[
              SizedBox(height: 10.h),
              Text(
                msg,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.amber400 : AppColors.amber600,
                ),
              ),
            ] else ...[
              SizedBox(height: 8.h),
              Text(
                'Speak clearly at native pace — locks automatically when matched.',
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  color: textMuted,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCompareFallback(Color textPrimary, Color textMuted) {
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

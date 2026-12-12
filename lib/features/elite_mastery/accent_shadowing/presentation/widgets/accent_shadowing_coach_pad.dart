import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_compare_panel.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice-only calm coaching pad: 0.75x/1.0x speed toggle, tempo listen,
/// live mic with green/amber word diff, and optional A/B audio compare.
class AccentShadowingCoachPad extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final Set<int> anchorIndices;
  final List<String> acceptedVariants;
  final bool isSlowSpeed;
  final bool isCurrentPassCleared;
  final VoidCallback onToggleSpeed;
  final VoidCallback onPlayTempo;
  final VoidCallback? onHearAndShadow;
  final VoidCallback? onSpeechStarted;
  final VoidCallback onPassCleared;
  final int? targetWpm;

  const AccentShadowingCoachPad({
    super.key,
    required this.controller,
    required this.targetWords,
    this.anchorIndices = const {},
    required this.acceptedVariants,
    required this.isSlowSpeed,
    required this.isCurrentPassCleared,
    required this.onToggleSpeed,
    required this.onPlayTempo,
    this.onHearAndShadow,
    this.onSpeechStarted,
    required this.onPassCleared,
    this.targetWpm,
  });

  @override
  Widget build(BuildContext context) {
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.cardDecoration(context, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PracticeTempoControlBar(
            isSlowSpeed: isSlowSpeed,
            onPlayTempo: onPlayTempo,
            onToggleSpeed: onToggleSpeed,
          ),
          SizedBox(height: 14.h),
          ValueListenableBuilder<bool>(
            valueListenable: controller.isQuietCompareMode,
            builder: (context, compareMode, _) {
              if (compareMode) {
                return AccentShadowingComparePanel(
                  controller: controller,
                  targetWords: targetWords,
                  anchorIndices: anchorIndices,
                  speedMultiplier: isSlowSpeed ? 0.75 : 1.0,
                  onConfirmClear: onPassCleared,
                );
              }
              return _LiveCoachMicBody(
                controller: controller,
                targetWords: targetWords,
                anchorIndices: anchorIndices,
                acceptedVariants: acceptedVariants,
                isCleared: isCurrentPassCleared,
                targetWpm: targetWpm,
                speedMultiplier: isSlowSpeed ? 0.75 : 0.90,
                primaryInk: primaryInk,
                secondaryInk: secondaryInk,
                emeraldInk: emeraldInk,
                amberInk: amberInk,
                onHearAndShadow: onHearAndShadow,
                onSpeechStarted: onSpeechStarted,
                onPassed: onPassCleared,
              );
            },
          ),
          SizedBox(height: 8.h),
          ValueListenableBuilder<bool>(
            valueListenable: controller.isQuietCompareMode,
            builder: (context, compareMode, _) {
              return Align(
                alignment: Alignment.center,
                child: TextButton(
                  key: const Key('practice_mode_switch'),
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => controller.toggleCompareMode(!compareMode),
                  child: Text(
                    compareMode
                        ? context.tr(
                            'games.accent_shadowing_back_live_mic',
                            fallback: 'Back to Live Mic',
                          )
                        : context.tr(
                            'games.accent_shadowing_quiet_mode',
                            fallback: 'In a quiet place? Record instead',
                          ),
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: secondaryInk,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LiveCoachMicBody extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final Set<int> anchorIndices;
  final List<String> acceptedVariants;
  final bool isCleared;
  final int? targetWpm;
  final double speedMultiplier;
  final Color primaryInk;
  final Color secondaryInk;
  final Color emeraldInk;
  final Color amberInk;
  final VoidCallback? onHearAndShadow;
  final VoidCallback? onSpeechStarted;
  final VoidCallback onPassed;

  const _LiveCoachMicBody({
    required this.controller,
    required this.targetWords,
    required this.anchorIndices,
    required this.acceptedVariants,
    required this.isCleared,
    this.targetWpm,
    required this.speedMultiplier,
    required this.primaryInk,
    required this.secondaryInk,
    required this.emeraldInk,
    required this.amberInk,
    this.onHearAndShadow,
    this.onSpeechStarted,
    required this.onPassed,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.isListening,
        controller.spokenText,
        controller.matchedWordIndices,
        controller.statusMessage,
        controller.diagnosticTip,
      ]),
      builder: (context, _) {
        final listening = controller.isListening.value;
        final spoken = controller.spokenText.value;
        final matched = controller.matchedWordIndices.value;
        final msg = controller.statusMessage.value;
        final tip = controller.diagnosticTip.value;

        return Column(
          children: [
            ScaleButton(
              key: const Key('practice_mic_button'),
              onTap: isCleared
                  ? null
                  : () {
                      if (listening) {
                        controller.stopListening();
                      } else {
                        onSpeechStarted?.call();
                        controller.startLiveShadowing(
                          targetWords: targetWords,
                          acceptedVariants: acceptedVariants,
                          anchorIndices: anchorIndices,
                          passThreshold: 0.70,
                          targetWpm: targetWpm,
                          onPassed: onPassed,
                        );
                      }
                    },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    vertical: 14.h,
                    horizontal: 16.w,
                  ),
                  decoration: BoxDecoration(
                    color: isCleared
                        ? AppColors.emerald500
                        : (listening
                              ? AppColors.rose500
                              : CategoryColors.eliteMastery),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCleared
                            ? Icons.check_circle_rounded
                            : (listening
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded),
                        color: Colors.white,
                        size: 22.sp,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          isCleared
                              ? context.tr(
                                  'games.accent_shadowing_pass_complete',
                                  fallback: 'Done! Tap Continue',
                                )
                              : (listening
                                    ? context.tr(
                                        'games.accent_shadowing_listening_stop',
                                        fallback: 'Listening... Tap to Stop',
                                      )
                                    : context.tr(
                                        'games.accent_shadowing_tap_pass',
                                        fallback: 'Speak This Step',
                                      )),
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
            if (!isCleared && onHearAndShadow != null) ...[
              SizedBox(height: 8.h),
              HearAndShadowBar(
                isHeadphoneMode: controller.isHeadphoneMode,
                onToggleHeadphones: () {
                  controller.selectionHaptic();
                  controller.isHeadphoneMode.value =
                      !controller.isHeadphoneMode.value;
                },
                onHearAndShadow: listening ? null : onHearAndShadow,
                accentColor: amberInk,
              ),
            ],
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
                'Heard: "$spoken" (${matched.length}/${targetWords.length} words)',
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isCleared ? emeraldInk : primaryInk,
                ),
              ),
              if (!isCleared && matched.length < targetWords.length) ...[
                if (tip != null) ...[
                  SizedBox(height: 6.h),
                  Text(
                    tip,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: amberInk,
                    ),
                  ),
                ],
                SizedBox(height: 8.h),
                HearMissedLinkPill(
                  missedChunk: AccentShadowingEvaluator.extractMissedChunk(
                    targetWords,
                    matched,
                  ),
                  onTap: () => controller.playTts(
                    text: AccentShadowingEvaluator.extractMissedChunk(
                      targetWords,
                      matched,
                    ),
                    speedMultiplier: speedMultiplier,
                    label: 'missed',
                  ),
                ),
              ],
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
                  color: amberInk,
                ),
              ),
            ] else ...[
              SizedBox(height: 8.h),
              Text(
                'Speak smoothly — words turn green as you say them.',
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  color: secondaryInk,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

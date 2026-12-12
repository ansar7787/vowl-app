import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_compare_panel.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Practice-only calm coaching pad: 0.75x/1.0x speed toggle, tempo listen,
/// live mic with green/amber word diff, and optional A/B audio compare.
class AccentShadowingCoachPad extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final List<String> acceptedVariants;
  final bool isSlowSpeed;
  final bool isCurrentPassCleared;
  final VoidCallback onToggleSpeed;
  final VoidCallback onPlayTempo;
  final VoidCallback onPassCleared;

  const AccentShadowingCoachPad({
    super.key,
    required this.controller,
    required this.targetWords,
    required this.acceptedVariants,
    required this.isSlowSpeed,
    required this.isCurrentPassCleared,
    required this.onToggleSpeed,
    required this.onPlayTempo,
    required this.onPassCleared,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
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
          Row(
            children: [
              Expanded(
                child: ScaleButton(
                  key: const Key('practice_audio_button'),
                  onTap: onPlayTempo,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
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
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 92,
                  ),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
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
          ),
          SizedBox(height: 14.h),
          ValueListenableBuilder<bool>(
            valueListenable: controller.isQuietCompareMode,
            builder: (context, compareMode, _) {
              if (compareMode) {
                return AccentShadowingComparePanel(
                  controller: controller,
                  targetPhrase: targetWords.join(' '),
                  speedMultiplier: isSlowSpeed ? 0.75 : 1.0,
                  onConfirmClear: onPassCleared,
                );
              }
              return _LiveCoachMicBody(
                controller: controller,
                targetWords: targetWords,
                acceptedVariants: acceptedVariants,
                isCleared: isCurrentPassCleared,
                primaryInk: primaryInk,
                secondaryInk: secondaryInk,
                emeraldInk: emeraldInk,
                amberInk: amberInk,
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
                  onPressed: () => controller.toggleCompareMode(!compareMode),
                  child: Text(
                    compareMode
                        ? 'Switch to Live Speech Check'
                        : 'In a quiet place? Record & Compare instead',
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
  final List<String> acceptedVariants;
  final bool isCleared;
  final Color primaryInk;
  final Color secondaryInk;
  final Color emeraldInk;
  final Color amberInk;
  final VoidCallback onPassed;

  const _LiveCoachMicBody({
    required this.controller,
    required this.targetWords,
    required this.acceptedVariants,
    required this.isCleared,
    required this.primaryInk,
    required this.secondaryInk,
    required this.emeraldInk,
    required this.amberInk,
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
      ]),
      builder: (context, _) {
        final listening = controller.isListening.value;
        final spoken = controller.spokenText.value;
        final matched = controller.matchedWordIndices.value;
        final msg = controller.statusMessage.value;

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
                        controller.startLiveShadowing(
                          targetWords: targetWords,
                          acceptedVariants: acceptedVariants,
                          passThreshold: 0.70,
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
                        : (listening ? AppColors.rose500 : AppColors.indigo600),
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
                                  fallback: 'Pass Complete! Continue Below',
                                )
                              : (listening
                                    ? context.tr(
                                        'games.accent_shadowing_listening_stop',
                                        fallback: 'Listening... Tap to Stop',
                                      )
                                    : context.tr(
                                        'games.accent_shadowing_tap_pass',
                                        fallback: 'Tap to Shadow This Pass',
                                      )),
                          softWrap: true,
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
                'Heard: "$spoken" (${matched.length}/${targetWords.length} words locked)',
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isCleared ? emeraldInk : primaryInk,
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
                  color: amberInk,
                ),
              ),
            ] else ...[
              SizedBox(height: 8.h),
              Text(
                'Speak smoothly with the rhythm — matched words light up live.',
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

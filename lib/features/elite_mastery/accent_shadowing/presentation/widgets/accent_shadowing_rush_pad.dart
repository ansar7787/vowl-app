import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_mastery_compare.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';

/// Mastery-only live rush voice pad with compact Quiet/Compare fallback.
class AccentShadowingRushPad extends StatelessWidget {
  final AccentShadowingVoiceController controller;
  final List<String> targetWords;
  final Set<int> anchorIndices;
  final List<String> acceptedVariants;
  final double speedMultiplier;
  final bool isDark;
  final Color primaryColor;
  final bool isAnswered;
  final VoidCallback onPassed;
  final VoidCallback onNeedsPractice;
  final int? targetWpm;
  final VoidCallback? onHearAndShadow;

  const AccentShadowingRushPad({
    super.key,
    required this.controller,
    required this.targetWords,
    this.anchorIndices = const {},
    this.acceptedVariants = const [],
    required this.speedMultiplier,
    required this.isDark,
    required this.primaryColor,
    required this.isAnswered,
    required this.onPassed,
    required this.onNeedsPractice,
    this.targetWpm,
    this.onHearAndShadow,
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
                MasteryCompareFallback(
                  controller: controller,
                  targetWords: targetWords,
                  speedMultiplier: speedMultiplier,
                  isDark: isDark,
                  primaryColor: primaryColor,
                  isAnswered: isAnswered,
                  onPassed: onPassed,
                  onNeedsPractice: onNeedsPractice,
                ),
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  key: const Key('mastery_mode_switch'),
                  style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: isAnswered
                      ? null
                      : () => controller.toggleCompareMode(!compareMode),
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
              key: const Key('mastery_mic_button'),
              onTap: isAnswered
                  ? null
                  : () {
                      if (listening) {
                        controller.stopListening();
                      } else {
                        controller.startLiveShadowing(
                          targetWords: targetWords,
                          acceptedVariants: acceptedVariants,
                          anchorIndices: anchorIndices,
                          requireAnchors: true,
                          passThreshold: 0.74,
                          targetWpm: targetWpm,
                          enforcePace: targetWpm != null,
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
                                  fallback: 'Listening... Tap to Stop',
                                )
                              : context.tr(
                                  'games.accent_shadowing_shadow_now',
                                  fallback: 'Speak Now',
                                ),
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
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
            if (!isAnswered && onHearAndShadow != null) ...[
              SizedBox(height: 8.h),
              HearAndShadowBar(
                isHeadphoneMode: controller.isHeadphoneMode,
                onToggleHeadphones: () {
                  controller.selectionHaptic();
                  controller.isHeadphoneMode.value =
                      !controller.isHeadphoneMode.value;
                },
                onHearAndShadow: listening ? null : onHearAndShadow,
                accentColor: isDark
                    ? AppColors.amber400
                    : CategoryColors.eliteMasteryDark,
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
              if (!isAnswered && matched.length < targetWords.length) ...[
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
                      color: isDark
                          ? AppColors.amber400
                          : CategoryColors.eliteMasteryDark,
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
                  color: isDark
                      ? AppColors.amber400
                      : CategoryColors.eliteMasteryDark,
                ),
              ),
            ] else ...[
              SizedBox(height: 8.h),
              Text(
                'Speak at a steady, natural pace.',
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
}

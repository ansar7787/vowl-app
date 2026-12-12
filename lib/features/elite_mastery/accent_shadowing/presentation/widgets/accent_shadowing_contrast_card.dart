import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Flat-vs-Native contrast card for the Accent Shadowing Learn phase.
class AccentShadowingContrastCard extends StatelessWidget {
  final String targetPhrase;
  final String flatBreakdown;
  final String nativeSpokenGuide;
  final String ipa;
  final String scenario;
  final String mouthTip;
  final List<String> linkingNotes;
  final bool showNativeFlow;
  final bool isPlayingAudio;
  final String activeAudioLabel;
  final Set<int> matchedWordIndices;
  final Set<int> stressIndices;
  final String intonationTone;
  final VoidCallback onToggleMode;
  final VoidCallback onPlayFlat;
  final VoidCallback onPlayNative;
  final ValueChanged<String>? onWordTap;

  const AccentShadowingContrastCard({
    super.key,
    required this.targetPhrase,
    required this.flatBreakdown,
    required this.nativeSpokenGuide,
    required this.ipa,
    required this.scenario,
    required this.mouthTip,
    required this.linkingNotes,
    required this.showNativeFlow,
    required this.isPlayingAudio,
    required this.activeAudioLabel,
    required this.matchedWordIndices,
    this.stressIndices = const {},
    this.intonationTone = 'fall',
    required this.onToggleMode,
    required this.onPlayFlat,
    required this.onPlayNative,
    this.onWordTap,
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
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final words = targetPhrase
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(16.r),
          decoration: ElitePhaseHelper.heroCardDecoration(
            context,
            accentColor: showNativeFlow
                ? AppColors.indigo500
                : AppColors.slate500,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (scenario.isNotEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.indigo500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 13.sp,
                            color: indigoInk,
                          ),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(
                              scenario,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: indigoInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cyan400.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      ipa,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: ElitePhaseHelper.accentInk(
                          context,
                          AppColors.cyan400,
                          const Color(0xFF0E7490),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 7.w,
                runSpacing: 6.h,
                children: List.generate(words.length, (i) {
                  final matched = matchedWordIndices.contains(i);
                  final isStressed = stressIndices.contains(i);
                  final chip = AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: matched
                          ? AppColors.emerald500.withValues(
                              alpha: dark ? 0.25 : 0.16,
                            )
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8.r),
                      border: isStressed && !matched
                          ? Border(
                              bottom: BorderSide(
                                color: indigoInk.withValues(alpha: 0.65),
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
                        fontSize: 21.sp,
                        fontWeight: FontWeight.w800,
                        color: matched ? emeraldInk : primaryInk,
                        height: 1.3,
                      ),
                    ),
                  );
                  if (onWordTap == null) return chip;
                  return Semantics(
                    button: true,
                    label: 'Hear word ${words[i]}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8.r),
                      onTap: () => onWordTap!(words[i]),
                      child: chip,
                    ),
                  );
                }),
              ),
              if (showNativeFlow) ...[
                SizedBox(height: 10.h),
                ShadowMelodyCurve(
                  wordCount: words.length,
                  anchorIndices: stressIndices,
                  intonationTone: intonationTone,
                  progress: isPlayingAudio ? 1.0 : 0.65,
                  accentColor: indigoInk,
                ),
              ],
              SizedBox(height: 14.h),
              ScaleButton(
                key: const Key('learn_contrast_toggle'),
                onTap: onToggleMode,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: EdgeInsets.all(4.r),
                    decoration: BoxDecoration(
                      color: dark ? AppColors.slate800 : AppColors.slate100,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: dark ? AppColors.slate700 : AppColors.slate200,
                      ),
                    ),
                    child: Row(
                      children: [
                        ContrastModeChip(
                          label: context.tr(
                            'games.accent_shadowing_flat_words',
                            fallback: 'Flat Words',
                          ),
                          icon: Icons.view_week_rounded,
                          active: !showNativeFlow,
                          activeColor: AppColors.slate600,
                        ),
                        ContrastModeChip(
                          label: context.tr(
                            'games.accent_shadowing_native_flow',
                            fallback: 'Native Flow',
                          ),
                          icon: Icons.graphic_eq_rounded,
                          active: showNativeFlow,
                          activeColor: AppColors.indigo500,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Container(
                  key: ValueKey(showNativeFlow),
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: showNativeFlow
                        ? AppColors.indigo500.withValues(
                            alpha: dark ? 0.16 : 0.08,
                          )
                        : (dark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: showNativeFlow
                          ? AppColors.indigo500.withValues(alpha: 0.35)
                          : (dark ? AppColors.slate700 : AppColors.slate300),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showNativeFlow
                            ? 'HOW IT ACTUALLY SOUNDS ALOUD'
                            : 'WORD-BY-WORD (WHAT TO AVOID)',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: showNativeFlow ? indigoInk : secondaryInk,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        showNativeFlow ? nativeSpokenGuide : flatBreakdown,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: primaryInk,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: AudioContrastButton(
                      key: const Key('learn_hear_flat_button'),
                      label: context.tr(
                        'games.accent_shadowing_hear_flat',
                        fallback: 'Hear Flat',
                      ),
                      icon: Icons.slow_motion_video_rounded,
                      isActive: isPlayingAudio && activeAudioLabel == 'flat',
                      accentColor: AppColors.slate600,
                      onTap: onPlayFlat,
                      reduceMotion: reduceMotion,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: AudioContrastButton(
                      key: const Key('learn_audio_button'),
                      label: context.tr(
                        'games.accent_shadowing_hear_native',
                        fallback: 'Hear Native',
                      ),
                      icon: Icons.volume_up_rounded,
                      isActive: isPlayingAudio && activeAudioLabel == 'native',
                      accentColor: AppColors.indigo500,
                      onTap: onPlayNative,
                      reduceMotion: reduceMotion,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        MouthCueNoteCard(mouthTip: mouthTip, linkingNotes: linkingNotes),
      ],
    );
  }
}

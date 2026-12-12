import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_melody_curve.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_quiet_rhythm_quiz.dart';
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
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      CategoryColors.eliteMasteryDark,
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
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: showNativeFlow
                ? CategoryColors.eliteMastery
                : (dark ? AppColors.slate700 : AppColors.slate300),
            borderWidth: 1.5,
            radius: 16,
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
                        color: CategoryColors.eliteMastery.withValues(
                          alpha: dark ? 0.16 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 14.sp,
                            color: categoryInk,
                          ),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(
                              scenario,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                                color: categoryInk,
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
                      color: ElitePhaseHelper.subCardColor(context),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      ipa,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        color: secondaryInk,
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
                              alpha: dark ? 0.22 : 0.14,
                            )
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8.r),
                      border: isStressed && !matched
                          ? Border(
                              bottom: BorderSide(
                                color: categoryInk.withValues(alpha: 0.7),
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
                        fontSize: isStressed ? 19.sp : 18.sp,
                        fontWeight: isStressed
                            ? FontWeight.w700
                            : FontWeight.w600,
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
                  accentColor: categoryInk,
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
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: dark ? AppColors.slate700 : AppColors.slate200,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ContrastModeChip(
                            label: context.tr(
                              'games.accent_shadowing_flat_words',
                              fallback: 'Word by Word',
                            ),
                            icon: Icons.view_week_rounded,
                            active: !showNativeFlow,
                            activeColor: AppColors.slate600,
                          ),
                          ContrastModeChip(
                            label: context.tr(
                              'games.accent_shadowing_native_flow',
                              fallback: 'Natural Flow',
                            ),
                            icon: Icons.graphic_eq_rounded,
                            active: showNativeFlow,
                            activeColor: CategoryColors.eliteMastery,
                          ),
                        ],
                      ),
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
                        ? CategoryColors.eliteMastery.withValues(
                            alpha: dark ? 0.14 : 0.08,
                          )
                        : (dark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: showNativeFlow
                          ? CategoryColors.eliteMastery.withValues(alpha: 0.35)
                          : (dark ? AppColors.slate700 : AppColors.slate300),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showNativeFlow
                            ? 'How it sounds together'
                            : 'Word by word',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: showNativeFlow ? categoryInk : secondaryInk,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        showNativeFlow ? nativeSpokenGuide : flatBreakdown,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                          color: primaryInk,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: AudioContrastButton(
                        key: const Key('learn_hear_flat_button'),
                        label: context.tr(
                          'games.accent_shadowing_hear_flat',
                          fallback: 'Hear Word by Word',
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
                          fallback: 'Hear Natural',
                        ),
                        icon: Icons.volume_up_rounded,
                        isActive:
                            isPlayingAudio && activeAudioLabel == 'native',
                        accentColor: CategoryColors.eliteMastery,
                        onTap: onPlayNative,
                        reduceMotion: reduceMotion,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10.h),
              buildShadowingTranslateBar(
                context,
                key: ValueKey('learn_phrase_translate_$targetPhrase'),
                text: targetPhrase,
                accentColor: categoryInk,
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

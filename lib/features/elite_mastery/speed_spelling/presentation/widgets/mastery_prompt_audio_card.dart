import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/tts_speak_icon.dart';

/// Real-world context prompt card with 1.0x / 0.7x playback and optional
/// muted-mode IPA sound cue toggle for the Mastery Speed Pad screen.
class MasteryPromptAudioCard extends StatelessWidget {
  final EliteMasteryQuest quest;
  final bool isDark;
  final Color primaryColor;
  final bool showIpaClue;
  final VoidCallback onSpeakNormal;
  final VoidCallback onSpeakSlow;
  final VoidCallback? onSpeakContext;
  final VoidCallback? onToggleIpaClue;
  final VoidCallback? onCompareSounds;

  const MasteryPromptAudioCard({
    super.key,
    required this.quest,
    required this.isDark,
    required this.primaryColor,
    this.showIpaClue = false,
    required this.onSpeakNormal,
    required this.onSpeakSlow,
    this.onSpeakContext,
    this.onToggleIpaClue,
    this.onCompareSounds,
  });

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? Colors.white : AppColors.slate900;
    final subColor = isDark ? AppColors.slate300 : AppColors.slate700;
    final instructionInk = isDark
        ? CategoryColors.accessibleAccent(primaryColor, isDark: true)
        : CategoryColors.eliteMasteryDark;
    final hearButtonBg = isDark
        ? primaryColor
        : CategoryColors.eliteMasteryDark;

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.35),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (quest.instruction.isNotEmpty)
            Text(
              quest.instruction,
              key: const Key('speed_spelling_instruction_banner'),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: instructionInk,
              ),
            ),
          if (quest.question != null && quest.question!.trim().isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              quest.question!,
              key: const Key('speed_spelling_context_prompt'),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: titleColor,
                height: 1.35,
              ),
            ),
            SizedBox(height: 6.h),
            PhaseTranslateBar(
              buttonKey: const Key('mastery_clue_translate_button'),
              originalText: quest.question!,
              accentColor: instructionInk,
              label: 'Translate clue',
              minTouchTarget: 48,
              stopAudioOnToggle: true,
            ),
          ],
          if (showIpaClue &&
              quest.targetAccent != null &&
              quest.targetAccent!.trim().isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              'Sound: ${quest.targetAccent!}',
              key: const Key('speed_spelling_ipa_clue_text'),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: instructionInk,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: context.tr(
                    'games.semantic_replay_audio',
                    fallback: 'Replay audio',
                  ),
                  child: ScaleButton(
                    key: const Key('speed_spelling_replay_audio_button'),
                    onTap: onSpeakNormal,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: EdgeInsets.symmetric(horizontal: 14.w),
                      decoration: BoxDecoration(
                        color: hearButtonBg,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SpeedSpellingSpeakIcon(
                            color: Colors.white,
                            size: 20.r,
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: Text(
                              'Hear Word',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                shadows: const [
                                  Shadow(
                                    color: AppColors.goldShadow,
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: 'Hear word slowly',
                child: ScaleButton(
                  key: const Key('speed_spelling_slow_audio_button'),
                  onTap: onSpeakSlow,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 64,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate800 : AppColors.slate100,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isDark ? AppColors.slate700 : AppColors.slate300,
                      ),
                    ),
                    child: Text(
                      '0.7x',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: subColor,
                      ),
                    ),
                  ),
                ),
              ),
              if (onToggleIpaClue != null &&
                  quest.targetAccent != null &&
                  quest.targetAccent!.trim().isNotEmpty) ...[
                SizedBox(width: 8.w),
                Semantics(
                  button: true,
                  label: showIpaClue
                      ? 'Hide pronunciation cue'
                      : 'Show pronunciation cue',
                  child: ScaleButton(
                    key: const Key('speed_spelling_ipa_clue_toggle'),
                    onTap: onToggleIpaClue,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 56,
                        minHeight: 48,
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: showIpaClue
                            ? primaryColor.withValues(
                                alpha: isDark ? 0.2 : 0.14,
                              )
                            : (isDark
                                  ? AppColors.slate800
                                  : AppColors.slate100),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: showIpaClue
                              ? primaryColor.withValues(alpha: 0.6)
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                        ),
                      ),
                      child: Text(
                        'IPA',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: showIpaClue ? instructionInk : subColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (onSpeakContext != null &&
              quest.usageContext != null &&
              quest.usageContext!.trim().isNotEmpty) ...[
            SizedBox(height: 8.h),
            Semantics(
              button: true,
              label: 'Hear word inside example sentence',
              child: ScaleButton(
                key: const Key('speed_spelling_context_audio_button'),
                onTap: onSpeakContext,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.slate800 : AppColors.slate100,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? AppColors.slate700 : AppColors.slate300,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.record_voice_over_rounded,
                        size: 16.sp,
                        color: instructionInk,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'Hear Sentence',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: subColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (onCompareSounds != null) ...[
            SizedBox(height: 8.h),
            Semantics(
              button: true,
              label: 'Compare your spelling sound against target word',
              child: ScaleButton(
                key: const Key('speed_spelling_compare_sound_button'),
                onTap: onCompareSounds,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.hearing_rounded,
                        size: 16.sp,
                        color: instructionInk,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          'Compare Sound',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: instructionInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

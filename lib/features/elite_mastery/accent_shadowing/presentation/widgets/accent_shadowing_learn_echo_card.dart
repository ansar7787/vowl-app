import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_contrast_controls.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_quiet_rhythm_quiz.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Optional zero-penalty echo practice & natural-flow explanation cards for Learn phase.
class AccentShadowingLearnEchoCard extends StatelessWidget {
  final AccentShadowingVoiceController voice;
  final List<String> words;
  final ValueNotifier<bool> hasEchoed;
  final String targetPhrase;
  final String explanation;

  const AccentShadowingLearnEchoCard({
    super.key,
    required this.voice,
    required this.words,
    required this.hasEchoed,
    required this.targetPhrase,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(14.r),
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: AppColors.emerald500,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge([
              voice.isListening,
              voice.spokenText,
              hasEchoed,
            ]),
            builder: (context, _) {
              final listening = voice.isListening.value;
              final echoed = hasEchoed.value;
              final spoken = voice.spokenText.value;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.mic_none_rounded,
                        size: 16.sp,
                        color: emeraldInk,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          'Try saying it',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: emeraldInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  ScaleButton(
                    key: const Key('learn_echo_mic_button'),
                    onTap: () {
                      if (listening) {
                        voice.stopListening();
                      } else {
                        voice.startLiveShadowing(
                          targetWords: words,
                          passThreshold: 0.65,
                          onPassed: () => hasEchoed.value = true,
                        );
                      }
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 11.h,
                        ),
                        decoration: BoxDecoration(
                          color: echoed
                              ? AppColors.emerald500
                              : (listening
                                    ? AppColors.rose500
                                    : AppColors.emerald500.withValues(
                                        alpha: dark ? 0.18 : 0.12,
                                      )),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: AppColors.emerald500.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              echoed
                                  ? Icons.check_circle_rounded
                                  : (listening
                                        ? Icons.stop_rounded
                                        : Icons.mic_rounded),
                              size: 18.sp,
                              color: echoed || listening
                                  ? Colors.white
                                  : emeraldInk,
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Text(
                                echoed
                                    ? context.tr(
                                        'games.accent_shadowing_nice_rhythm',
                                        fallback: 'Sounds good!',
                                      )
                                    : (listening
                                          ? context.tr(
                                              'games.accent_shadowing_listening_stop',
                                              fallback:
                                                  'Listening... Tap to Stop',
                                            )
                                          : context.tr(
                                              'games.accent_shadowing_try_aloud',
                                              fallback: 'Say It Out Loud',
                                            )),
                                softWrap: true,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: echoed || listening
                                      ? Colors.white
                                      : emeraldInk,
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
                      soundLevel: voice.soundLevel,
                      active: true,
                      color: AppColors.rose500,
                    ),
                  ],
                  if (spoken.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      'Heard: "$spoken"',
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        color: primaryInk,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        if (explanation.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why it sounds natural',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: categoryInk,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  explanation,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w400,
                    color: primaryInk,
                    height: 1.45,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 10.h),
                  child: buildShadowingTranslateBar(
                    context,
                    key: ValueKey('learn_note_translate_$explanation'),
                    text: explanation,
                    accentColor: categoryInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

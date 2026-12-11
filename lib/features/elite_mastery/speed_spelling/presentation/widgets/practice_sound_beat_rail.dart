import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';

/// Guided Sound-Beat Rail for the Practice phase ("Sound-Beat Chunk Forge").
///
/// Displays the real-world sentence prompt, whole-word audio replay, and
/// segmented spoken beat slots where grapheme chunks snap into place.
class PracticeSoundBeatRail extends StatelessWidget {
  final SpeedSpellingPracticeItem item;
  final List<int?> placedPoolIndices;
  final int activeBeatIndex;
  final Set<int> lockedCorrectBeats;
  final Set<int> highlightedWrongBeats;
  final bool isVerifiedCorrect;
  final int shakeCount;
  final VoidCallback onPlayWord;
  final ValueChanged<int> onTapBeatSlot;

  const PracticeSoundBeatRail({
    super.key,
    required this.item,
    required this.placedPoolIndices,
    required this.activeBeatIndex,
    required this.lockedCorrectBeats,
    required this.highlightedWrongBeats,
    required this.isVerifiedCorrect,
    required this.shakeCount,
    required this.onPlayWord,
    required this.onTapBeatSlot,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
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
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(14.r),
          decoration: ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: AppColors.amber500,
            borderWidth: 1.4,
            radius: 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: [
                  _PracticeTag(
                    label: 'CEFR ${item.cefr}',
                    bg: AppColors.indigo500.withValues(alpha: 0.14),
                    fg: indigoInk,
                  ),
                  _PracticeTag(
                    label: item.spellingRule,
                    bg: AppColors.amber400.withValues(alpha: 0.16),
                    fg: amberInk,
                  ),
                  _PracticeTag(
                    label: item.difficultyTier,
                    bg: AppColors.emerald500.withValues(alpha: 0.14),
                    fg: emeraldInk,
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Build the word sound by sound:',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: mutedInk,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          item.contextSentence.isNotEmpty
                              ? item.contextSentence
                              : 'Listen and snap each sound chunk below.',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Semantics(
                    button: true,
                    label: 'Hear word pronunciation',
                    child: ScaleButton(
                      key: const Key('practice_audio_button'),
                      onTap: onPlayWord,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.amber500.withValues(
                            alpha: dark ? 0.22 : 0.16,
                          ),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: AppColors.amber500.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Icon(
                          Icons.volume_up_rounded,
                          size: 22.r,
                          color: amberInk,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        ShakeableWrapper(
          shakeCount: shakeCount,
          offset: 5.0,
          duration: const Duration(milliseconds: 260),
          child: Container(
            key: const Key('practice_sound_beat_rail'),
            padding: EdgeInsets.all(14.r),
            decoration: ElitePhaseHelper.cardDecoration(
              context,
              borderAccent: isVerifiedCorrect
                  ? AppColors.emerald500
                  : AppColors.slate400,
              borderWidth: isVerifiedCorrect ? 1.6 : 1.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isVerifiedCorrect
                      ? 'All sound beats locked!'
                      : 'Tap a beat slot to target or clear it:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isVerifiedCorrect ? emeraldInk : mutedInk,
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8.w,
                  runSpacing: 10.h,
                  children: List.generate(item.soundBeats.length, (i) {
                    final beat = item.soundBeats[i];
                    final poolIdx = i < placedPoolIndices.length
                        ? placedPoolIndices[i]
                        : null;
                    final placedText =
                        (poolIdx != null && poolIdx < item.chunkPool.length)
                        ? item.chunkPool[poolIdx]
                        : '';
                    final isLocked = lockedCorrectBeats.contains(i);
                    final isWrong = highlightedWrongBeats.contains(i);
                    final isActive =
                        !isVerifiedCorrect && !isLocked && activeBeatIndex == i;

                    final borderColor = isLocked || isVerifiedCorrect
                        ? AppColors.emerald500
                        : (isWrong
                              ? AppColors.amber500
                              : (isActive
                                    ? AppColors.indigo500
                                    : (dark
                                          ? AppColors.slate700
                                          : AppColors.slate300)));
                    final fillColor = isLocked || isVerifiedCorrect
                        ? AppColors.emerald500.withValues(
                            alpha: dark ? 0.18 : 0.1,
                          )
                        : (isWrong
                              ? AppColors.amber500.withValues(
                                  alpha: dark ? 0.18 : 0.12,
                                )
                              : (dark
                                    ? AppColors.slate800
                                    : AppColors.slate50));

                    return Semantics(
                      button: !isLocked && !isVerifiedCorrect,
                      label:
                          'Beat ${i + 1} (${beat.beatAudio}): ${placedText.isEmpty ? "empty" : placedText}',
                      child: ScaleButton(
                        key: Key('practice_beat_slot_$i'),
                        onTap: (isLocked || isVerifiedCorrect)
                            ? null
                            : () => onTapBeatSlot(i),
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 64,
                            minHeight: 58,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: fillColor,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: borderColor,
                              width: isActive || isLocked || isWrong
                                  ? 2.0
                                  : 1.2,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                beat.beatAudio.isNotEmpty
                                    ? '/${beat.beatAudio}/'
                                    : 'Beat ${i + 1}',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  color: mutedInk,
                                ),
                              ),
                              SizedBox(height: 3.h),
                              Text(
                                placedText.isEmpty ? '___' : placedText,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isLocked || isVerifiedCorrect
                                      ? emeraldInk
                                      : (placedText.isEmpty
                                            ? mutedInk
                                            : primaryInk),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PracticeTag extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _PracticeTag({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

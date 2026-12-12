import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/practice_sentence_header.dart';

/// Guided Sound-Beat Rail for the Practice phase ("Sound-Beat Chunk Forge").
class PracticeSoundBeatRail extends StatelessWidget {
  final SpeedSpellingPracticeItem item;
  final List<int?> placedPoolIndices;
  final int activeBeatIndex;
  final Set<int> lockedCorrectBeats;
  final Set<int> highlightedWrongBeats;
  final bool isVerifiedCorrect;
  final bool isSlowAudio;
  final int shakeCount;
  final VoidCallback onPlayWord;
  final VoidCallback onToggleSpeed;
  final ValueChanged<String>? onPlayAnchor;
  final ValueChanged<int> onTapBeatSlot;

  const PracticeSoundBeatRail({
    super.key,
    required this.item,
    required this.placedPoolIndices,
    required this.activeBeatIndex,
    required this.lockedCorrectBeats,
    required this.highlightedWrongBeats,
    required this.isVerifiedCorrect,
    required this.isSlowAudio,
    required this.shakeCount,
    required this.onPlayWord,
    required this.onToggleSpeed,
    this.onPlayAnchor,
    required this.onTapBeatSlot,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PracticeSentenceHeader(
          item: item,
          placedPoolIndices: placedPoolIndices,
          isVerifiedCorrect: isVerifiedCorrect,
          isSlowAudio: isSlowAudio,
          onPlayWord: onPlayWord,
          onToggleSpeed: onToggleSpeed,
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
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isLocked || isVerifiedCorrect) ...[
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 12.sp,
                                      color: emeraldInk,
                                    ),
                                    SizedBox(width: 3.w),
                                  ],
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
                                ],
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
                if (!isVerifiedCorrect &&
                    onPlayAnchor != null &&
                    activeBeatIndex >= 0 &&
                    activeBeatIndex < item.soundBeats.length &&
                    item
                        .soundBeats[activeBeatIndex]
                        .soundExample
                        .isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Center(
                    child: ScaleButton(
                      key: const Key('practice_beat_anchor_button'),
                      onTap: () => onPlayAnchor!(
                        item.soundBeats[activeBeatIndex].soundExample,
                      ),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigo500.withValues(
                            alpha: dark ? 0.20 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.hearing_rounded,
                              size: 16.sp,
                              color: ElitePhaseHelper.accentInk(
                                context,
                                AppColors.indigo400,
                                AppColors.indigo600,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Flexible(
                              child: Text(
                                'Hear beat sound (like "${item.soundBeats[activeBeatIndex].soundExample}")',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: ElitePhaseHelper.accentInk(
                                    context,
                                    AppColors.indigo400,
                                    AppColors.indigo600,
                                  ),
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
          ),
        ),
      ],
    );
  }
}

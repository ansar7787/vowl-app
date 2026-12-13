import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_doctor_healed_view.dart';
import 'story_translate_bar.dart';

/// Guided repair board for the Practice Phase ("Story Doctor").
class StoryDoctorBoard extends StatelessWidget {
  final PracticeStoryItem item;
  final bool isGlitchPicked;
  final bool isHealed;
  final List<String> healedLines;
  final Set<int> checkedSafeLines;
  final String? coachingMessage;
  final int shakeCount;
  final ValueChanged<int> onLineTap;
  final ValueChanged<int> onGapTap;
  final VoidCallback onListenHealed;

  const StoryDoctorBoard({
    super.key,
    required this.item,
    required this.isGlitchPicked,
    required this.isHealed,
    required this.healedLines,
    this.checkedSafeLines = const {},
    required this.coachingMessage,
    required this.shakeCount,
    required this.onLineTap,
    required this.onGapTap,
    required this.onListenHealed,
  });

  @override
  Widget build(BuildContext context) {
    if (isHealed) {
      return StoryDoctorHealedView(
        item: item,
        healedLines: healedLines,
        onListen: onListenHealed,
      );
    }

    if (isGlitchPicked) {
      final remaining = StoryBuilderController.remainingLinesForDoctor(item);
      final liftedSentence = item.brokenStory[item.glitchedIndex];
      return ShakeableWrapper(
        shakeCount: shakeCount,
        offset: 5.0,
        duration: const Duration(milliseconds: 240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PickedSentenceBanner(sentence: liftedSentence),
            SizedBox(height: 12.h),
            if (coachingMessage != null) ...[
              StoryDoctorCoachingCard(message: coachingMessage!),
              SizedBox(height: 12.h),
            ],
            for (var gap = 0; gap <= remaining.length; gap++) ...[
              _InsertionGapTarget(gapIndex: gap, onTap: () => onGapTap(gap)),
              if (gap < remaining.length) ...[
                SizedBox(height: 8.h),
                _StaticContextLine(sentence: remaining[gap]),
                SizedBox(height: 8.h),
              ],
            ],
          ],
        ),
      );
    }

    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 5.0,
      duration: const Duration(milliseconds: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (coachingMessage != null) ...[
            StoryDoctorCoachingCard(message: coachingMessage!),
            SizedBox(height: 12.h),
          ],
          for (var i = 0; i < item.brokenStory.length; i++) ...[
            _BrokenLineButton(
              index: i,
              sentence: item.brokenStory[i],
              isCheckedSafe: checkedSafeLines.contains(i),
              onTap: () => onLineTap(i),
            ),
            if (i < item.brokenStory.length - 1) SizedBox(height: 10.h),
          ],
        ],
      ),
    );
  }
}

class _BrokenLineButton extends StatelessWidget {
  final int index;
  final String sentence;
  final bool isCheckedSafe;
  final VoidCallback onTap;

  const _BrokenLineButton({
    required this.index,
    required this.sentence,
    required this.isCheckedSafe,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final badgeAccent = isCheckedSafe
        ? AppColors.emerald500
        : AppColors.indigo500;
    return Container(
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: isCheckedSafe
            ? AppColors.emerald500.withValues(alpha: 0.65)
            : (dark ? AppColors.slate600 : AppColors.slate300),
        radius: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScaleButton(
            key: Key('practice_line_$index'),
            debounceDuration: const Duration(milliseconds: 120),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 6.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26.r,
                      height: 26.r,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badgeAccent.withValues(alpha: dark ? 0.2 : 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w700,
                          color: ElitePhaseHelper.accentInk(
                            context,
                            isCheckedSafe
                                ? AppColors.emerald400
                                : AppColors.indigo400,
                            isCheckedSafe
                                ? AppColors.emerald600
                                : AppColors.indigo600,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        sentence,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          height: 1.45,
                          fontWeight: FontWeight.w400,
                          color: ElitePhaseHelper.primaryInk(context),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Icon(
                      isCheckedSafe
                          ? Icons.check_circle_outline_rounded
                          : Icons.touch_app_rounded,
                      size: 18.r,
                      color: isCheckedSafe
                          ? ElitePhaseHelper.accentInk(
                              context,
                              AppColors.emerald400,
                              AppColors.emerald600,
                            )
                          : ElitePhaseHelper.mutedInk(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          StoryTranslateBar(
            text: sentence,
            margin: EdgeInsets.fromLTRB(44.w, 0, 12.w, 8.h),
          ),
        ],
      ),
    );
  }
}

class _PickedSentenceBanner extends StatelessWidget {
  final String sentence;

  const _PickedSentenceBanner({required this.sentence});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Container(
      key: const Key('practice_picked_line_banner'),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColors.indigo500.withValues(alpha: dark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.indigo500, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Good catch — tap where this sentence fits:',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    color: ElitePhaseHelper.accentInk(
                      context,
                      AppColors.indigo400,
                      AppColors.indigo600,
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Listen to selected sentence',
                child: ScaleButton(
                  key: const Key('practice_picked_audio_button'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () =>
                      ElitePhaseHelper.playAudio(sentence, speed: 0.44),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.volume_up_rounded,
                        size: 18.r,
                        color: ElitePhaseHelper.accentInk(
                          context,
                          AppColors.indigo400,
                          AppColors.indigo600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            sentence,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: ElitePhaseHelper.primaryInk(context),
            ),
          ),
          StoryTranslateBar(text: sentence),
        ],
      ),
    ).animate().fadeIn(duration: 180.ms).scale(begin: const Offset(0.97, 0.97));
  }
}

class _InsertionGapTarget extends StatelessWidget {
  final int gapIndex;
  final VoidCallback onTap;

  const _InsertionGapTarget({required this.gapIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    return ScaleButton(
      key: Key('practice_gap_$gapIndex'),
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: AppColors.indigo500.withValues(alpha: dark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: AppColors.indigo500.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_circle_outline_rounded,
                size: 18.r,
                color: indigoInk,
              ),
              SizedBox(width: 6.w),
              Flexible(
                child: Text(
                  'Put it here',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w600,
                    color: indigoInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaticContextLine extends StatelessWidget {
  final String sentence;

  const _StaticContextLine({required this.sentence});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: dark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: dark ? AppColors.slate700 : AppColors.slate200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sentence,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5.sp,
              height: 1.4,
              color: ElitePhaseHelper.secondaryInk(context),
            ),
          ),
          StoryTranslateBar(text: sentence),
        ],
      ),
    );
  }
}

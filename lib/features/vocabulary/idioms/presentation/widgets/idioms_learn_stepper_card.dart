import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_learn_beat_views.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_learn_context_beat.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Interactive 3-beat "Metaphor Story Stepper" card for Idioms Learn Phase.
class IdiomsLearnStepperCard extends StatelessWidget {
  final IdiomLearnItem item;
  final int currentIndex;
  final int totalCount;
  final int currentBeat;
  final String? selectedReaction;
  final bool? reactionCorrect;
  final int shakeCount;
  final bool isSpeaking;
  final bool nudgeReaction;
  final Color primaryColor;
  final ScrollController? scrollController;
  final ValueChanged<int> onBeatTap;
  final ValueChanged<String> onSpeak;
  final ValueChanged<String> onSelectReaction;

  const IdiomsLearnStepperCard({
    super.key,
    required this.item,
    required this.currentIndex,
    required this.totalCount,
    required this.currentBeat,
    required this.selectedReaction,
    required this.reactionCorrect,
    required this.shakeCount,
    required this.isSpeaking,
    required this.nudgeReaction,
    required this.primaryColor,
    this.scrollController,
    required this.onBeatTap,
    required this.onSpeak,
    required this.onSelectReaction,
  });

  static const _beatLabels = ['1. Literal', '2. Meaning', '3. Example'];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return VocabularyScrollbar(
      controller: scrollController,
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopProgressRow(isDark),
            SizedBox(height: 8.h),
            _buildLevelProgressBar(isDark),
            SizedBox(height: 12.h),
            _buildHeadlineCard(isDark, reduceMotion),
            SizedBox(height: 12.h),
            _buildBeatTabs(isDark),
            SizedBox(height: 12.h),
            RepaintBoundary(
              child: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : VowlMotion.medium,
                switchInCurve: VowlMotion.entranceCurve,
                switchOutCurve: VowlMotion.exitCurve,
                child: KeyedSubtree(
                  key: ValueKey('${item.id}_beat_$currentBeat'),
                  child: switch (currentBeat) {
                    0 => IdiomsLearnBeat1Literal(
                      item: item,
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                    1 => IdiomsLearnBeat2Meaning(
                      item: item,
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                    _ => IdiomsLearnBeat3Context(
                      item: item,
                      primaryColor: primaryColor,
                      isDark: isDark,
                      reduceMotion: reduceMotion,
                      nudgeReaction: nudgeReaction,
                      shakeCount: shakeCount,
                      selectedReaction: selectedReaction,
                      reactionCorrect: reactionCorrect,
                      onSpeak: onSpeak,
                      onSelectReaction: onSelectReaction,
                    ),
                  },
                ),
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildTopProgressRow(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Idiom ${currentIndex + 1} of $totalCount',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
        ),
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: isDark ? 0.16 : 0.1),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
            ),
            child: Text(
              item.topicTag,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLevelProgressBar(bool isDark) {
    final segments = totalCount <= 0 ? 1 : totalCount;
    return Row(
      children: List.generate(segments, (i) {
        final isDone = i < currentIndex;
        final isCurrent = i == currentIndex;
        return Expanded(
          child: Container(
            height: 5.h,
            margin: EdgeInsets.only(right: i < segments - 1 ? 6.w : 0),
            decoration: BoxDecoration(
              color: isDone
                  ? AppColors.emerald500
                  : (isCurrent
                        ? primaryColor
                        : (isDark ? AppColors.slate800 : AppColors.slate200)),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeadlineCard(bool isDark, bool reduceMotion) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.32 : 0.22),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.register,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  item.word,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Builder(
            builder: (context) {
              final label = isSpeaking
                  ? context.tr('idioms_game.speaking', fallback: 'Speaking')
                  : context.tr('idioms_game.hear', fallback: 'Hear');
              final btn = _buildSpeakerChip(isSpeaking, label);
              return (!reduceMotion && isSpeaking)
                  ? btn
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scale(
                          begin: const Offset(1.0, 1.0),
                          end: const Offset(1.05, 1.05),
                          duration: 450.ms,
                        )
                  : btn;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpeakerChip(bool speaking, String label) {
    return ScaleButton(
      onTap: () => onSpeak(item.word),
      child: Container(
        constraints: BoxConstraints(minWidth: 48.r, minHeight: 48.r),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: speaking ? primaryColor : primaryColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              speaking ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
              size: 20.r,
              color: speaking ? Colors.white : primaryColor,
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: speaking ? Colors.white : primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBeatTabs(bool isDark) {
    return Row(
      children: List.generate(_beatLabels.length, (idx) {
        final active = idx == currentBeat;
        final visited = idx <= currentBeat;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: idx < 2 ? 8.w : 0),
            child: ScaleButton(
              onTap: () => onBeatTap(idx),
              child: Container(
                constraints: BoxConstraints(minHeight: 44.h),
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: active
                      ? primaryColor
                      : (visited
                            ? primaryColor.withValues(alpha: 0.12)
                            : (isDark ? AppColors.slate900 : Colors.white)),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: active
                        ? primaryColor
                        : (isDark ? AppColors.slate800 : AppColors.slate200),
                  ),
                ),
                child: Center(
                  child: Text(
                    _beatLabels[idx],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: active
                          ? Colors.white
                          : (isDark ? AppColors.slate300 : AppColors.slate700),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

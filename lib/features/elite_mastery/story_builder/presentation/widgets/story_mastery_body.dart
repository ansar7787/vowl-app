import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/game_mechanics/speaking/speak_to_confirm_overlay.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';
import '../controllers/story_builder_controller.dart';
import 'story_deck_grid.dart';
import 'story_rush_header.dart';
import 'story_stitch_canvas.dart';

/// Main scrollable gameplay body for Mastery Story Builder.
class StoryMasteryBody extends StatelessWidget {
  final int level;
  final EliteMasteryLoaded state;
  final ThemeResult theme;
  final ScrollController scrollController;
  final GlobalKey<SpeedChallengeTimerState>? timerKey;
  final List<int> stitchedIndices;
  final int? brokenSeamIndex;
  final int comboStreak;
  final int shakeCount;
  final bool hintLockedSlot0;
  final bool isFirstStagePassed;
  final bool isAnswered;
  final ValueChanged<int> onCardTap;
  final ValueChanged<int> onPopFromPosition;
  final VoidCallback onSubmitStitch;
  final VoidCallback onTimeUp;
  final ValueChanged<bool> onVoiceFinale;

  const StoryMasteryBody({
    super.key,
    required this.level,
    required this.state,
    required this.theme,
    required this.scrollController,
    required this.timerKey,
    required this.stitchedIndices,
    required this.brokenSeamIndex,
    required this.comboStreak,
    required this.shakeCount,
    required this.hintLockedSlot0,
    required this.isFirstStagePassed,
    required this.isAnswered,
    required this.onCardTap,
    required this.onPopFromPosition,
    required this.onSubmitStitch,
    required this.onTimeUp,
    required this.onVoiceFinale,
  });

  @override
  Widget build(BuildContext context) {
    final EliteMasteryQuest quest = state.currentQuest;
    final sentences = quest.sentences ?? const <String>[];
    final roles = StoryBuilderController.parsePlotRoles(
      quest.plotStructure,
      sentences.length,
    );
    final showRoles = StoryBuilderController.shouldShowRoleHints(
      level,
      state.isHintVisible,
    );
    final linkCues = StoryBuilderController.parseLinkCues(quest.shadowingFocus);
    final timerSec = StoryBuilderController.timerDurationSeconds(
      quest.speedMultiplier,
    );
    final remaining = <int>[
      for (var i = 0; i < sentences.length; i++)
        if (!stitchedIndices.contains(i)) i,
    ];
    final readyToLock =
        !isFirstStagePassed &&
        !isAnswered &&
        sentences.isNotEmpty &&
        stitchedIndices.length == sentences.length;
    final fullStory =
        (quest.textToSpeak != null && quest.textToSpeak!.trim().isNotEmpty)
        ? quest.textToSpeak!.trim()
        : StoryBuilderController.buildStitchedParagraph(
            quest.correctOrder ?? stitchedIndices,
            sentences,
          );

    return SingleChildScrollView(
      key: const Key('story_builder_scroll_view'),
      controller: scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isHintVisible) ...[
            EliteHintCard(
              hintText: quest.hint,
              isVisible: true,
              onShowHint: () {},
              primaryColor: theme.primaryColor,
            ),
            SizedBox(height: 12.h),
          ],
          StoryRushHeader(
            level: level,
            quest: quest,
            theme: theme,
            timerSeconds: timerSec,
            timerKey: timerKey,
            showTimer: !isFirstStagePassed && !isAnswered,
            comboStreak: comboStreak,
            onTimeUp: onTimeUp,
          ),
          SizedBox(height: 12.h),
          ShakeableWrapper(
            shakeCount: shakeCount,
            offset: 6.0,
            duration: const Duration(milliseconds: 260),
            child: StoryStitchCanvas(
              sentences: sentences,
              stitchedIndices: stitchedIndices,
              roles: roles,
              linkCues: linkCues,
              sequenceLogic: quest.sequenceLogic,
              showRoleHints: showRoles,
              brokenSeamIndex: brokenSeamIndex,
              isLocked: isFirstStagePassed,
              isHintLockedSlot0: hintLockedSlot0,
              theme: theme,
              onPopFromPosition: onPopFromPosition,
              onListenStory: () =>
                  ElitePhaseHelper.playAudio(fullStory, speed: 0.44),
            ),
          ),
          SizedBox(height: 12.h),
          if (!isFirstStagePassed && !isAnswered) ...[
            if (remaining.isNotEmpty) ...[
              Text(
                showRoles
                    ? 'Next (${stitchedIndices.length + 1} of ${sentences.length}): ${stitchedIndices.length < roles.length ? roles[stitchedIndices.length] : 'Next step'}'
                    : 'Next (${stitchedIndices.length + 1} of ${sentences.length})',
                key: const Key('mastery_next_role_label'),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: ElitePhaseHelper.secondaryInk(context),
                ),
              ),
              SizedBox(height: 8.h),
            ],
            StoryDeckGrid(
              sentences: sentences,
              remainingIndices: remaining,
              linkCues: linkCues,
              isHintVisible: state.isHintVisible,
              theme: theme,
              onCardTap: onCardTap,
            ),
            if (readyToLock) ...[
              SizedBox(height: 14.h),
              ScaleButton(
                key: const Key('story_builder_finalize_button'),
                debounceDuration: const Duration(milliseconds: 120),
                onTap: onSubmitStitch,
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  decoration: BoxDecoration(
                    color: theme.primaryColor,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          'Check & Read Aloud',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.5.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.12),
            ],
          ],
          if (isFirstStagePassed && !isAnswered)
            SpeakToConfirmOverlay(
              key: const Key('story_builder_speak_overlay'),
              expectedText: fullStory,
              ttsText: fullStory,
              hideExpectedText: true,
              threshold: 0.55,
              title: 'Read Your Story Aloud',
              subtitle:
                  'Read your finished story aloud to complete this round.',
              primaryColor: theme.primaryColor,
              isPositioned: false,
              onConfirmed: () => onVoiceFinale(true),
              onSkipped: () => onVoiceFinale(false),
            ),
          SizedBox(height: isAnswered ? 160.h : 48.h),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/game_mechanics/speaking/speak_to_confirm_overlay.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_halves_grid.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_link_bridge.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_rush_hud.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';

/// Scrollable Mastery Rush body hosting the HUD, Split-Half Bridge, optional
/// visual/origin card, hint box, 6-tile halves grid, and voice confirmation.
class IdiomMasteryArena extends StatelessWidget {
  final EliteMasteryLoaded state;
  final IdiomMasteryController controller;
  final ScrollController scrollController;
  final GlobalKey<SpeedChallengeTimerState> timerKey;
  final ThemeResult theme;
  final bool isFirstStagePassed;
  final bool isAnswered;
  final VoidCallback onTimeUp;
  final ValueChanged<int> onTapHalf;
  final ValueChanged<bool> onVerbalSubmit;

  const IdiomMasteryArena({
    super.key,
    required this.state,
    required this.controller,
    required this.scrollController,
    required this.timerKey,
    required this.theme,
    required this.isFirstStagePassed,
    required this.isAnswered,
    required this.onTimeUp,
    required this.onTapHalf,
    required this.onVerbalSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final quest = state.currentQuest;

    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.shuffledHalves,
        controller.originalIndices,
        controller.firstSlotShuffledIdx,
        controller.secondSlotShuffledIdx,
        controller.isStage1Locked,
        controller.comboStreak,
        controller.shakeCount,
        controller.durationSeconds,
        controller.lastSolveMs,
        controller.isFastSolve,
        controller.bestSolveMs,
      ]),
      builder: (context, _) {
        final expectedIdiom =
            quest.idiom ?? quest.correctAnswer ?? controller.assembledIdiom;

        return RawScrollbar(
          controller: scrollController,
          thumbColor: theme.primaryColor.withValues(alpha: 0.5),
          radius: Radius.circular(8.r),
          thickness: 4.w,
          child: CustomScrollView(
            key: const Key('idiom_match_scroll_view'),
            controller: scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Clearance so GameScaffold's top-right peeking mascot never overlaps Rush HUD.
              SliverToBoxAdapter(child: SizedBox(height: 44.h)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          IdiomRushHud(
                            timerKey: timerKey,
                            durationSeconds: controller.durationSeconds.value,
                            comboStreak: controller.comboStreak.value,
                            lastSolveMs: controller.lastSolveMs.value,
                            isFastSolve: controller.isFastSolve.value,
                            bestSolveMs: controller.bestSolveMs.value,
                            difficultyTier: quest.difficultyTier,
                            primaryColor: theme.primaryColor,
                            onTimeUp: onTimeUp,
                          ),
                          SizedBox(height: 12.h),
                          IdiomLinkBridge(
                            instruction: quest.instruction,
                            question: quest.question ?? '',
                            firstHalf: controller.firstSlotText,
                            secondHalf: controller.secondSlotText,
                            isLocked: controller.isStage1Locked.value,
                            shakeCount: controller.shakeCount.value,
                            primaryColor: theme.primaryColor,
                            visualMetaphor: quest.visualMetaphor,
                            idiomOrigin: quest.idiomOrigin,
                            sayItContext: quest.textToSpeak,
                            showInsightCard:
                                state.isHintVisible ||
                                controller.isStage1Locked.value,
                            onTapFirstSlot: () {
                              final idx = controller.firstSlotShuffledIdx.value;
                              if (idx != null) onTapHalf(idx);
                            },
                          ),
                          if (state.isHintVisible) ...[
                            SizedBox(height: 12.h),
                            EliteHintCard(
                              hintText: quest.hint,
                              isVisible: true,
                              onShowHint: () {},
                              primaryColor: theme.primaryColor,
                            ),
                          ],
                          SizedBox(height: 14.h),
                          IdiomHalvesGrid(
                            halves: controller.shuffledHalves.value,
                            originalIndices: controller.originalIndices.value,
                            firstSelectedIdx:
                                controller.firstSlotShuffledIdx.value,
                            secondSelectedIdx:
                                controller.secondSlotShuffledIdx.value,
                            removedOriginalIndices: state.removedIndices,
                            isLocked:
                                controller.isStage1Locked.value || isAnswered,
                            primaryColor: theme.primaryColor,
                            onTapHalf: onTapHalf,
                          ),
                          if (isFirstStagePassed && !isAnswered) ...[
                            SizedBox(height: 16.h),
                            SpeakToConfirmOverlay(
                              expectedText: expectedIdiom,
                              ttsText: quest.textToSpeak ?? expectedIdiom,
                              displayText: expectedIdiom,
                              title: context.tr(
                                'games.idiom_match_speak_title',
                                fallback: 'SPEAK THE IDIOM',
                              ),
                              subtitle: context.tr(
                                'games.idiom_match_speak_subtitle',
                                fallback:
                                    'Say the completed idiom aloud to lock it in',
                              ),
                              displayFontSize: 16.sp,
                              displayFontWeight: FontWeight.w700,
                              displayTextAlign: TextAlign.center,
                              primaryColor: theme.primaryColor,
                              isPositioned: false,
                              onConfirmed: () => onVerbalSubmit(true),
                              onSkipped: () => onVerbalSubmit(false),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: isAnswered ? 140.h : 48.h),
              ),
            ],
          ),
        );
      },
    );
  }
}

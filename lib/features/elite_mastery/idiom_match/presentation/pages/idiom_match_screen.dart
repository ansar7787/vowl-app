import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/game_mechanics/speaking/speak_to_confirm_overlay.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_halves_grid.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_link_bridge.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_rush_hud.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';

/// Mastery Phase screen for Idiom Match ("Idiom Link Rush").
class IdiomMatchScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const IdiomMatchScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.idiomMatch,
  });

  @override
  State<IdiomMatchScreen> createState() => _IdiomMatchScreenState();
}

class _IdiomMatchScreenState extends State<IdiomMatchScreen>
    with
        GameScreenMixin<IdiomMatchScreen>,
        EliteMasteryGameScreenMixin<IdiomMatchScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) =>
      context.tr('games.level_complete_caps', fallback: 'LEVEL COMPLETE!');

  late final IdiomMasteryController _controller;
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  EliteMasteryQuest? _activeQuest;

  @override
  void initState() {
    super.initState();
    _controller = IdiomMasteryController();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initEliteMasteryGame();

    final initial = context.read<EliteMasteryBloc>().state;
    if (initial is EliteMasteryLoaded && initial.quests.isNotEmpty) {
      _activeQuest = initial.currentQuest;
      _controller.loadQuest(initial.currentQuest);
      if (initial.answerStatus.isAnswered) {
        isAnsweredNotifier.value = true;
        isCorrectNotifier.value = initial.lastAnswerCorrect;
      }
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    _controller.dispose();
    disposeEliteMasteryGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    _controller.resetForNewQuestion();
    if (_activeQuest != null) {
      _controller.loadQuest(_activeQuest!, forceReset: true);
    }
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void onEliteMasteryStateChanged(
    BuildContext context,
    EliteMasteryState state,
  ) {
    if (state is EliteMasteryLoading) {
      isAnsweredNotifier.value = false;
      isCorrectNotifier.value = null;
      isFirstStagePassedNotifier.value = false;
      _controller.resetForNewQuestion();
      return;
    }
    if (state is EliteMasteryLoaded && state.quests.isNotEmpty) {
      _activeQuest = state.currentQuest;
      _controller.loadQuest(state.currentQuest);
    }
    super.onEliteMasteryStateChanged(context, state);
    if (state is EliteMasteryGameOver) {
      isAnsweredNotifier.value = false;
    }
  }

  void _scrollToSpeakPrompt() {
    _scrollTimer?.cancel();
    _scrollTimer = Timer(const Duration(milliseconds: 140), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _onTapHalf(EliteMasteryQuest quest, int shuffledIdx) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    final outcome = _controller.tapHalfTile(shuffledIdx);
    if (outcome == LinkEvalOutcome.none) {
      hapticService.selection();
      return;
    }

    if (outcome == LinkEvalOutcome.matched) {
      // Stop countdown immediately so the player is never timed out mid-speech.
      timerKey?.currentState?.stop();
      hapticService.success();
      isFirstStagePassedNotifier.value = true;
      _scrollToSpeakPrompt();
    } else {
      timerKey?.currentState?.stop();
      submitWrongAnswer(quest: quest, userAnswer: _controller.assembledIdiom);
    }
  }

  void _onTimeUp(EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    _controller.markTimeout();
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  void _submitVerbalEvaluation(bool nailedIt, EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value) return;
    if (nailedIt) {
      context.read<EliteMasteryBloc>().add(const EliteSpeakConfirmed(5));
      submitCorrectAnswer();
    } else {
      submitWrongAnswer(
        quest: quest.copyWith(
          question: 'Speak the idiom aloud',
          correctAnswer: quest.idiom ?? quest.correctAnswer ?? '',
        ),
        userAnswer: '[Skipped speaking]',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final theme = LevelThemeHelper.getTheme(
      widget.gameType.name,
      level: widget.level,
      isDark: isDark,
      isMidnight: isMidnight,
    );

    return BlocConsumer<EliteMasteryBloc, EliteMasteryState>(
      listenWhen: (prev, curr) =>
          curr is EliteMasteryLoading || eliteMasteryListenWhen(prev, curr),
      listener: onEliteMasteryStateChanged,
      builder: (context, state) {
        final quest = (state is EliteMasteryLoaded && state.quests.isNotEmpty)
            ? state.currentQuest
            : null;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
            isFirstStagePassedNotifier,
          ]),
          builder: (context, _) {
            final isAnswered =
                isAnsweredNotifier.value ||
                (state is EliteMasteryLoaded && state.answerStatus.isAnswered);
            final isCorrect =
                isCorrectNotifier.value ??
                (state is EliteMasteryLoaded ? state.lastAnswerCorrect : null);

            return EliteBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnswered,
              state: state,
              isCorrect: isCorrect,
              isFinalFailure:
                  state is EliteMasteryLoaded &&
                  (state.isFinalFailure || state.livesRemaining <= 0),
              showConfetti: showConfettiNotifier.value,
              useScrolling: false,
              disablePadding: true,
              fullScreenContent: true,
              visualConfig: quest?.visualConfig,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onContinue: dispatchNextQuestion,
              onHint: () {},
              child: _buildBody(context, state, theme),
            );
          },
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    EliteMasteryState state,
    ThemeResult theme,
  ) {
    if (state is EliteMasteryLoaded) {
      return _buildRushArena(context, state, theme);
    }
    if (state is EliteMasteryGameOver) {
      return Opacity(
        opacity: 0.5,
        child: AbsorbPointer(
          child: _buildRushArena(
            context,
            EliteMasteryLoaded(
              quests: state.quests,
              currentIndex: state.currentIndex,
              livesRemaining: 0,
            ),
            theme,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildRushArena(
    BuildContext context,
    EliteMasteryLoaded state,
    ThemeResult theme,
  ) {
    if (state.quests.isEmpty) return const SizedBox.shrink();
    final quest = state.currentQuest;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.shuffledHalves,
        _controller.originalIndices,
        _controller.firstSlotShuffledIdx,
        _controller.secondSlotShuffledIdx,
        _controller.isStage1Locked,
        _controller.comboStreak,
        _controller.shakeCount,
        _controller.durationSeconds,
      ]),
      builder: (context, _) {
        final expectedIdiom =
            quest.idiom ?? quest.correctAnswer ?? _controller.assembledIdiom;

        return RawScrollbar(
          controller: _scrollController,
          thumbColor: theme.primaryColor.withValues(alpha: 0.5),
          radius: Radius.circular(8.r),
          thickness: 4.w,
          child: CustomScrollView(
            key: const Key('idiom_match_scroll_view'),
            controller: _scrollController,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      IdiomRushHud(
                        timerKey: timerKey!,
                        durationSeconds: _controller.durationSeconds.value,
                        comboStreak: _controller.comboStreak.value,
                        difficultyTier: quest.difficultyTier,
                        primaryColor: theme.primaryColor,
                        onTimeUp: () => _onTimeUp(quest),
                      ),
                      SizedBox(height: 12.h),
                      IdiomLinkBridge(
                        instruction: quest.instruction,
                        question: quest.question ?? '',
                        firstHalf: _controller.firstSlotText,
                        secondHalf: _controller.secondSlotText,
                        isLocked: _controller.isStage1Locked.value,
                        shakeCount: _controller.shakeCount.value,
                        primaryColor: theme.primaryColor,
                        onTapFirstSlot: () {
                          final idx = _controller.firstSlotShuffledIdx.value;
                          if (idx != null) _onTapHalf(quest, idx);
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
                        halves: _controller.shuffledHalves.value,
                        originalIndices: _controller.originalIndices.value,
                        firstSelectedIdx:
                            _controller.firstSlotShuffledIdx.value,
                        secondSelectedIdx:
                            _controller.secondSlotShuffledIdx.value,
                        removedOriginalIndices: state.removedIndices,
                        isLocked:
                            _controller.isStage1Locked.value ||
                            isAnsweredNotifier.value,
                        primaryColor: theme.primaryColor,
                        onTapHalf: (idx) => _onTapHalf(quest, idx),
                      ),
                    ],
                  ),
                ),
              ),
              if (isFirstStagePassedNotifier.value && !isAnsweredNotifier.value)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 16.h,
                    ),
                    child: SpeakToConfirmOverlay(
                      expectedText: expectedIdiom,
                      ttsText: quest.textToSpeak ?? expectedIdiom,
                      displayText: expectedIdiom,
                      title: 'SPEAK THE IDIOM',
                      subtitle: 'Say the completed idiom aloud to lock it in',
                      displayFontSize: 16.sp,
                      displayFontWeight: FontWeight.w700,
                      displayTextAlign: TextAlign.center,
                      primaryColor: theme.primaryColor,
                      isPositioned: false,
                      onConfirmed: () => _submitVerbalEvaluation(true, quest),
                      onSkipped: () => _submitVerbalEvaluation(false, quest),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: isAnsweredNotifier.value ? 140.h : 48.h,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

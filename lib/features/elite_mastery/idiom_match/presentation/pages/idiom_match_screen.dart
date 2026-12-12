import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_weak_memory_store.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_mastery_arena.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';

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
    _controller.loadBestTime(widget.level);
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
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
  void onGamePaused() {
    _controller.pauseAttemptClock();
    PhaseTtsHelper.stopAll(stopService: true);
    super.onGamePaused();
  }

  @override
  void onGameResumed() {
    super.onGameResumed();
    if (!isAnsweredNotifier.value && !isFirstStagePassedNotifier.value) {
      _controller.resumeAttemptClock();
    }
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
      _recordWeakQuest(quest);
      submitWrongAnswer(quest: quest, userAnswer: _controller.assembledIdiom);
    }
  }

  void _onTimeUp(EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    _controller.markTimeout();
    _recordWeakQuest(quest);
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  void _recordWeakQuest(EliteMasteryQuest quest) {
    final idiom = (quest.idiom ?? quest.correctAnswer ?? '').trim();
    if (idiom.isEmpty) return;
    unawaited(
      IdiomWeakMemoryStore.recordWeak(
        WeakIdiomEntry(
          idiom: idiom,
          sentence: quest.textToSpeak ?? '',
          note: quest.explanation ?? '',
          fromLevel: level,
        ),
      ),
    );
  }

  void _submitVerbalEvaluation(bool nailedIt, EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value) return;
    if (nailedIt) {
      final idiom = (quest.idiom ?? quest.correctAnswer ?? '').trim();
      if (idiom.isNotEmpty) {
        unawaited(IdiomWeakMemoryStore.markMastered(idiom));
      }
      context.read<EliteMasteryBloc>().add(const EliteSpeakConfirmed(5));
      submitCorrectAnswer();
    } else {
      _recordWeakQuest(quest);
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
    if (state is EliteMasteryLoaded && state.quests.isNotEmpty) {
      final quest = state.currentQuest;
      return IdiomMasteryArena(
        state: state,
        controller: _controller,
        scrollController: _scrollController,
        timerKey: timerKey!,
        theme: theme,
        isFirstStagePassed: isFirstStagePassedNotifier.value,
        isAnswered: isAnsweredNotifier.value,
        onTimeUp: () => _onTimeUp(quest),
        onTapHalf: (idx) => _onTapHalf(quest, idx),
        onVerbalSubmit: (ok) => _submitVerbalEvaluation(ok, quest),
      );
    }
    if (state is EliteMasteryGameOver && state.quests.isNotEmpty) {
      final snapshot = EliteMasteryLoaded(
        quests: state.quests,
        currentIndex: state.currentIndex,
        livesRemaining: 0,
      );
      final quest = snapshot.currentQuest;
      return Opacity(
        opacity: 0.5,
        child: AbsorbPointer(
          child: IdiomMasteryArena(
            state: snapshot,
            controller: _controller,
            scrollController: _scrollController,
            timerKey: timerKey!,
            theme: theme,
            isFirstStagePassed: false,
            isAnswered: true,
            onTimeUp: () => _onTimeUp(quest),
            onTapHalf: (_) {},
            onVerbalSubmit: (_) {},
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

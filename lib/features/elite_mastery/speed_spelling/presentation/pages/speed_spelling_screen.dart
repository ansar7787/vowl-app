import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';
import 'package:vowl/features/elite_mastery/presentation/themes/elite_level_theme.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_phase_shimmer.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_game_board.dart';

/// Mastery phase screen for Speed Spelling ("Reusable-Key Speed Pad").
///
/// Features blind audio-first dictation, a real-life context sentence, a
/// reusable Vowel/Consonant arcade pad with zero double-letter giveaways,
/// instant auto-evaluation on final letter, pause-aware speed timer, combo
/// streaks, and gold hint-slot locking.
class SpeedSpellingScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const SpeedSpellingScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.speedSpelling,
  });

  @override
  State<SpeedSpellingScreen> createState() => _SpeedSpellingScreenState();
}

class _SpeedSpellingScreenState extends State<SpeedSpellingScreen>
    with
        SingleTickerProviderStateMixin,
        GameScreenMixin<SpeedSpellingScreen>,
        EliteMasteryGameScreenMixin<SpeedSpellingScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) =>
      context.tr('games.level_complete_caps', fallback: 'LEVEL COMPLETE!');

  final ScrollController _scrollController = ScrollController();
  late final SpeedSpellingMasteryController _controller;
  late final AnimationController _timerController;
  Duration _activeDuration = const Duration(seconds: 10);
  EliteMasteryQuest? _activeQuest;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _controller = SpeedSpellingMasteryController();
    _controller.loadBestTime(widget.level);
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _timerController = AnimationController(
      vsync: this,
      duration: _activeDuration,
    )..addStatusListener(_onTimerStatusChanged);
    initGameLifecycle();
    initEliteMasteryGame();
  }

  @override
  void dispose() {
    PhaseTtsHelper.stopAll(stopService: true);
    _timerController.removeStatusListener(_onTimerStatusChanged);
    _timerController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    disposeEliteMasteryGame();
    super.dispose();
  }

  void _onTimerStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        mounted &&
        !isAnsweredNotifier.value &&
        _activeQuest != null) {
      _controller.recordMissedQuest(_activeQuest!);
      submitWrongAnswer(
        quest: _activeQuest!,
        userAnswer: _controller.currentGuess,
      );
    }
  }

  @override
  void onGamePaused() {
    _isPaused = true;
    _timerController.stop();
    super.onGamePaused();
  }

  @override
  void onGameResumed() {
    _isPaused = false;
    if (mounted &&
        !isAnsweredNotifier.value &&
        _activeQuest != null &&
        _timerController.status != AnimationStatus.completed) {
      _timerController.forward();
    }
    super.onGameResumed();
  }

  @override
  void onQuestionReset() {
    _controller.resetSlotsForRetry();
    _restartTimerAndSpeak();
  }

  void _restartTimerAndSpeak() {
    final quest = _activeQuest;
    if (quest == null || !mounted) return;
    _activeDuration = _controller.durationForQuest(quest);
    _timerController.duration = _activeDuration;
    _timerController.reset();
    if (!_isPaused && !isAnsweredNotifier.value) {
      _timerController.forward();
    }
    _controller.speakWord(quest.textToSpeak ?? quest.word ?? '');
  }

  void _syncActiveQuest(EliteMasteryLoaded state) {
    final quest = state.currentQuest;
    _activeQuest = quest;
    final configuredNew = _controller.configureForQuest(quest);
    if (configuredNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _restartTimerAndSpeak();
      });
    }
    if ((state.isHintVisible || state.isLetterRevealed) &&
        !isAnsweredNotifier.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || isAnsweredNotifier.value) return;
        final completed = _controller.applyHintReveal();
        if (completed != null) {
          _evaluateGuess(quest, completed);
        }
      });
    }
  }

  void _onKeyTap(EliteMasteryQuest quest, String letter) {
    if (isAnsweredNotifier.value) return;
    final completedGuess = _controller.tapKey(letter);
    if (completedGuess != null) {
      _evaluateGuess(quest, completedGuess);
    }
  }

  void _evaluateGuess(EliteMasteryQuest quest, String guess) {
    if (isAnsweredNotifier.value) return;
    _timerController.stop();
    final elapsedFraction = _timerController.value.clamp(0.0, 1.0);
    final elapsedMs = (_activeDuration.inMilliseconds * elapsedFraction)
        .round();
    final remaining = (1.0 - elapsedFraction).clamp(0.0, 1.0);
    final target = (quest.word ?? quest.correctAnswer ?? '')
        .trim()
        .toLowerCase();
    if (guess.toLowerCase() == target) {
      _controller.onQuestSolved(quest, elapsedMs, isFast: remaining >= 0.45);
      submitCorrectAnswer();
    } else {
      _controller.recordMissedQuest(quest);
      submitWrongAnswer(quest: quest, userAnswer: guess);
    }
  }

  KeyEventResult _handleHardwareKey(KeyEvent event) {
    final quest = _activeQuest;
    if (event is! KeyDownEvent ||
        quest == null ||
        _isPaused ||
        isAnsweredNotifier.value) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _controller.backspace();
      return KeyEventResult.handled;
    }
    final ch = event.character?.toLowerCase();
    if (ch != null &&
        ch.length == 1 &&
        ch.codeUnitAt(0) >= 97 &&
        ch.codeUnitAt(0) <= 122) {
      _onKeyTap(quest, ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void onMasteryLoadingReset() {
    _activeQuest = null;
    _isPaused = false;
    _timerController.stop();
    _controller.resetSession();
  }

  @override
  Widget build(BuildContext context) {
    final eliteTheme = EliteLevelTheme.of(
      context,
      widget.gameType.name,
      level: widget.level,
    );
    final isDark = eliteTheme.isDark;
    final theme = eliteTheme.source;

    return BlocConsumer<EliteMasteryBloc, EliteMasteryState>(
      listenWhen: eliteMasteryListenWhen,
      listener: (context, state) {
        if (state is EliteMasteryLoaded && state.answerStatus.isAnswered) {
          _timerController.stop();
        }
        if (state is EliteMasteryGameComplete) {
          _controller.finalizeLevelTime(widget.level);
        }
        onEliteMasteryStateChanged(context, state);
      },
      builder: (context, state) {
        if (state is EliteMasteryLoaded && state.quests.isNotEmpty) {
          _syncActiveQuest(state);
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
          ]),
          builder: (context, _) {
            return EliteBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              state: state,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure:
                  state.livesRemaining <= 0 ||
                  (state is EliteMasteryLoaded && state.isFinalFailure),
              showConfetti: showConfettiNotifier.value,
              useScrolling: false,
              disablePadding: true,
              fullScreenContent: true,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onContinue: dispatchNextQuestion,
              onHint: () {},
              child: _buildBody(context, state, isDark, theme),
            );
          },
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    EliteMasteryState state,
    bool isDark,
    ThemeResult theme,
  ) {
    if (state is EliteMasteryLoaded) {
      if (state.quests.isEmpty) {
        return ElitePhaseShimmer(primaryColor: theme.primaryColor);
      }
      return _buildGameUI(context, state, isDark, theme);
    }
    if (state is EliteMasteryGameOver) {
      if (state.quests.isEmpty) {
        return ElitePhaseShimmer(primaryColor: theme.primaryColor);
      }
      return buildGameOverBackdrop(
        opacity: 0.45,
        child: _buildGameUI(
          context,
          EliteMasteryLoaded(
            gameType: state.gameType,
            level: state.level,
            quests: state.quests,
            currentIndex: state.currentIndex,
            livesRemaining: 0,
          ),
          isDark,
          theme,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildGameUI(
    BuildContext context,
    EliteMasteryLoaded state,
    bool isDark,
    ThemeResult theme,
  ) {
    return MasteryGameBoard(
      scrollController: _scrollController,
      timerController: _timerController,
      activeDuration: _activeDuration,
      controller: _controller,
      state: state,
      level: widget.level,
      isDark: isDark,
      isAnswered: isAnsweredNotifier.value,
      isCorrect: isCorrectNotifier.value,
      theme: theme,
      onHardwareKey: _handleHardwareKey,
      onKeyTap: _onKeyTap,
    );
  }
}

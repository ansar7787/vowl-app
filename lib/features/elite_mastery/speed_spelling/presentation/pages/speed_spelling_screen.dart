import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_prompt_audio_card.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_reusable_keypad.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_speed_combo_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/mastery_word_slots.dart';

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
  Duration _activeDuration = const Duration(seconds: 24);
  EliteMasteryQuest? _activeQuest;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _controller = SpeedSpellingMasteryController();
    _timerController = AnimationController(
      vsync: this,
      duration: _activeDuration,
    )..addStatusListener(_onTimerStatusChanged);
    initGameLifecycle();
    initEliteMasteryGame();
  }

  @override
  void dispose() {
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
      _controller.recordWrong();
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
    final target = (quest.word ?? quest.correctAnswer ?? '')
        .trim()
        .toLowerCase();
    if (guess.toLowerCase() == target) {
      _controller.recordCorrect();
      submitCorrectAnswer();
    } else {
      _controller.recordWrong();
      submitWrongAnswer(quest: quest, userAnswer: guess);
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
      listener: (context, state) {
        if (state is EliteMasteryLoading) {
          _isPaused = false;
          _timerController.stop();
          _controller.resetSession();
          return;
        }
        if (state is EliteMasteryLoaded && state.answerStatus.isAnswered) {
          _timerController.stop();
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
      if (state.quests.isEmpty) return const SizedBox.shrink();
      return _buildGameUI(context, state, isDark, theme);
    }
    if (state is EliteMasteryGameOver) {
      if (state.quests.isEmpty) return const SizedBox.shrink();
      return Opacity(
        opacity: 0.45,
        child: AbsorbPointer(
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
    final quest = state.currentQuest;
    final spokenText = quest.textToSpeak ?? quest.word ?? '';

    return PhaseScrollbar(
      controller: _scrollController,
      category: 'elite_mastery',
      child: CustomScrollView(
        key: const Key('speed_spelling_scroll_view'),
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Top clearance for ElitePeekingMascot positioned at top: 4.h, right: 16.w
          SliverToBoxAdapter(child: SizedBox(height: 44.h)),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: _controller.comboStreak,
                    builder: (context, streak, _) {
                      return MasterySpeedComboBar(
                        timerController: _timerController,
                        totalDuration: _activeDuration,
                        level: widget.level,
                        difficultyTier: quest.difficultyTier,
                        speedMultiplier: quest.speedMultiplier ?? 1.0,
                        comboStreak: streak,
                        isAnswered: isAnsweredNotifier.value,
                        primaryColor: theme.primaryColor,
                        isDark: isDark,
                      );
                    },
                  ),
                  SizedBox(height: 12.h),
                  MasteryPromptAudioCard(
                    quest: quest,
                    isDark: isDark,
                    primaryColor: theme.primaryColor,
                    onSpeakNormal: () =>
                        _controller.speakWord(spokenText, rate: 0.48),
                    onSpeakSlow: () =>
                        _controller.speakWord(spokenText, rate: 0.34),
                  ),
                  SizedBox(height: 12.h),
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      _controller.slots,
                      _controller.activeSlotIndex,
                      _controller.lockedHintIndices,
                      _controller.shakeCount,
                    ]),
                    builder: (context, _) {
                      return MasteryWordSlots(
                        slots: _controller.slots.value,
                        targetWord: _controller.targetWord,
                        activeSlotIndex: _controller.activeSlotIndex.value,
                        lockedHintIndices: _controller.lockedHintIndices.value,
                        isAnswered: isAnsweredNotifier.value,
                        isCorrect: isCorrectNotifier.value,
                        shakeCount: _controller.shakeCount.value,
                        hasUnlockedInput: _controller.hasUnlockedInput,
                        primaryColor: theme.primaryColor,
                        isDark: isDark,
                        onTapSlot: _controller.tapSlot,
                        onBackspace: _controller.backspace,
                        onClear: _controller.clear,
                      );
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
                  ValueListenableBuilder<List<String>>(
                    valueListenable: _controller.consonantKeys,
                    builder: (context, consonants, _) {
                      return MasteryReusableKeypad(
                        vowelKeys: SpeedSpellingMasteryController.vowelKeys,
                        consonantKeys: consonants,
                        enabled: !isAnsweredNotifier.value,
                        isDark: isDark,
                        primaryColor: theme.primaryColor,
                        onKeyTap: (letter) => _onKeyTap(quest, letter),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: 80.h)),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_mastery_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_tts_helper.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_vault_sheet.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_combo_bar.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_feedback_panel.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_letter_rack.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_sentence_card.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery phase screen for Context Clues:
/// Context Meaning Cracker (Letter Rack Blitz under timer + combo streak).
class ContextCluesScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const ContextCluesScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.contextClues,
  });

  @override
  State<ContextCluesScreen> createState() => _ContextCluesScreenState();
}

class _ContextCluesScreenState extends State<ContextCluesScreen>
    with
        GameScreenMixin<ContextCluesScreen>,
        VocabularyGameScreenMixin<ContextCluesScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => 'LEVEL COMPLETE!';

  late final ContextCluesMasteryController _controller;
  VocabularyQuest? _lastQuest;

  @override
  void initState() {
    super.initState();
    _controller = ContextCluesMasteryController();
    _controller.loadVault();
    unawaited(ContextCluesTtsHelper.preWarmConfiguredLanguages());
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initVocabularyGame();
  }

  @override
  void dispose() {
    ContextCluesTtsHelper.stopAll();
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    final quest = _lastQuest;
    if (quest != null) {
      _controller.resetForNewQuest(quest);
    } else {
      _controller.resetForRetry();
    }
  }

  void _onLockMeaning(VocabularyQuest quest) {
    if (isAnsweredNotifier.value || !_controller.isGuessComplete) return;
    ContextCluesTtsHelper.stopAll();
    final matched = _controller.evaluateGuess(quest: quest);
    if (matched) {
      submitCorrectAnswer();
    } else {
      submitWrongAnswer(quest: quest, userAnswer: _controller.currentGuess);
    }
  }

  void _onTimeUp() {
    final quest = _lastQuest;
    if (quest == null || isAnsweredNotifier.value) return;
    ContextCluesTtsHelper.stopAll();
    _controller.recordTimeoutOrMistake(quest: quest);
    submitWrongAnswer(quest: quest, userAnswer: 'TIMEOUT');
  }

  void _openVaultSheet(Color accentColor) {
    hapticService.selection();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ListenableBuilder(
        listenable: Listenable.merge([
          _controller.weakEntries,
          _controller.clueStats,
        ]),
        builder: (context, _) => ContextCluesVaultSheet(
          entries: _controller.weakEntries.value,
          clueStats: _controller.clueStats.value,
          accentColor: accentColor,
          onClearVault: () {
            hapticService.selection();
            _controller.clearVault();
          },
        ),
      ),
    );
  }

  void _onContinuePressed() {
    ContextCluesTtsHelper.stopAll();
    final currentState = context.read<VocabularyBloc>().state;
    if (currentState is VocabularyLoaded &&
        !currentState.isFinalFailure &&
        currentState.livesRemaining > 0 &&
        isCorrectNotifier.value == false) {
      _controller.resetForRetry();
      context.read<VocabularyBloc>().add(const RetryCurrentQuestion());
    } else {
      dispatchNextQuestion();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) =>
          curr is VocabularyLoading || vocabularyListenWhen(prev, curr),
      listener: (context, state) {
        if (state is VocabularyLoading) {
          _controller.resetSession();
          isAnsweredNotifier.value = false;
          isCorrectNotifier.value = null;
          showConfettiNotifier.value = false;
          lastProcessedIndex = -1;
          timerKey = GlobalKey<SpeedChallengeTimerState>();
          return;
        }
        if (state is VocabularyLoaded && state.currentQuestOrNull != null) {
          _lastQuest = state.currentQuestOrNull;
          _controller.syncQuest(state.currentQuestOrNull!);
        }
        onVocabularyStateChanged(context, state);
      },
      builder: (context, state) {
        final theme = LevelThemeHelper.getTheme(
          'vocabulary',
          level: widget.level,
        );

        if (state is VocabularyLoaded && state.currentQuestOrNull != null) {
          _lastQuest = state.currentQuestOrNull;
          _controller.syncQuest(state.currentQuestOrNull!);
        }
        final quest = (state is VocabularyLoaded)
            ? state.currentQuestOrNull
            : _lastQuest;
        final totalQuests = (state is VocabularyLoaded) ? state.totalQuests : 3;
        final questIndex = (state is VocabularyLoaded) ? state.currentIndex : 0;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
            _controller.answerChars,
            _controller.rackLetters,
            _controller.placedRackIndices,
            _controller.hintIlluminated,
            _controller.streakNotifier,
            _controller.shakeTick,
            _controller.weakEntries,
            _controller.clueStats,
          ]),
          builder: (context, _) {
            final isAnswered = isAnsweredNotifier.value;
            final isCorrect = isCorrectNotifier.value;
            final isFinalFailure = (state is VocabularyLoaded)
                ? state.isFinalFailure
                : false;

            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              customHintText: quest?.hint,
              isAnswered: isAnswered,
              isCorrect: isCorrect,
              isFinalFailure: isFinalFailure,
              showConfetti: showConfettiNotifier.value,
              hasStage2: false,
              useScrolling: true,
              disablePadding: true,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onHint: _controller.applyHintLockFirstLetter,
              onContinue: _onContinuePressed,
              customFeedbackBuilder: (ctx, q, correct) {
                if (correct != true && !isFinalFailure) {
                  return const SizedBox.shrink();
                }
                return MasteryFeedbackPanel(
                  quest: q,
                  accentColor: correct == true
                      ? AppColors.emerald500
                      : theme.primaryColor,
                );
              },
              child: quest == null
                  ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 8.h),
                        MasteryComboBar(
                          timerKey: timerKey,
                          level: widget.level,
                          questIndex: questIndex,
                          totalQuests: totalQuests,
                          streak: _controller.streakNotifier.value,
                          weakWordsCount: _controller.weakEntries.value.length,
                          primaryColor: theme.primaryColor,
                          onTimeUp: _onTimeUp,
                          onOpenVault: () =>
                              _openVaultSheet(theme.primaryColor),
                        ),
                        SizedBox(height: 12.h),
                        MasterySentenceCard(
                          quest: quest,
                          primaryColor: theme.primaryColor,
                          highlightClues: _controller.hintIlluminated.value,
                          answerLength: _controller.answerChars.value.length,
                        ),
                        SizedBox(height: 16.h),
                        MasteryLetterRack(
                          answerChars: _controller.answerChars.value,
                          rackLetters: _controller.rackLetters.value,
                          placedRackIndices:
                              _controller.placedRackIndices.value,
                          isAnswered: isAnswered,
                          isCorrect: isCorrect,
                          shakeTick: _controller.shakeTick.value,
                          primaryColor: theme.primaryColor,
                          onTapSlot: (slotIdx) {
                            hapticService.selection();
                            _controller.tapSlot(slotIdx);
                          },
                          onTapRackTile: (rackIdx) {
                            hapticService.selection();
                            _controller.tapRackTile(rackIdx);
                          },
                          onClear: () {
                            hapticService.selection();
                            _controller.clearSlots();
                          },
                          onBackspace: () {
                            hapticService.selection();
                            _controller.backspace();
                          },
                          onLockMeaning: () => _onLockMeaning(quest),
                        ),
                        SizedBox(height: 24.h),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

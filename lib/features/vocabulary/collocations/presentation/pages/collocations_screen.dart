import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_board.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_mastery_feedback.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery phase screen for Collocations: "Double-Lock Pair Rush".
class CollocationsScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const CollocationsScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.collocations,
  });

  @override
  State<CollocationsScreen> createState() => _CollocationsScreenState();
}

class _CollocationsScreenState extends State<CollocationsScreen>
    with
        GameScreenMixin<CollocationsScreen>,
        VocabularyGameScreenMixin<CollocationsScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => 'LEVEL COMPLETE!';

  late final CollocationsMasteryController _controller;
  final ScrollController _scrollController = ScrollController();
  VocabularyQuest? _lastQuest;

  @override
  void initState() {
    super.initState();
    _controller = CollocationsMasteryController();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initVocabularyGame();
    unawaited(CollocationsTtsHelper.preWarmConfiguredLanguages());
  }

  @override
  void dispose() {
    CollocationsTtsHelper.stopAll();
    _scrollController.dispose();
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    CollocationsTtsHelper.stopAll();
    if (_lastQuest != null) {
      _controller.loadQuest(_lastQuest!, forceReset: true);
    }
  }

  void _handleAllLocked() {
    timerKey?.currentState?.stop();
    submitCorrectAnswer();
  }

  void _handleMismatch(VocabularyQuest quest, String attempt) {
    submitWrongAnswer(quest: quest, userAnswer: attempt);
  }

  void _handleTimeUp(VocabularyQuest quest) {
    if (isAnsweredNotifier.value) return;
    _controller.lockOnTimeout();
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);
    final timerSeconds = widget.level >= 100 ? 28 : 24;

    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) {
        if (curr is VocabularyLoading) return true;
        return vocabularyListenWhen(prev, curr);
      },
      listener: (context, state) {
        if (state is VocabularyLoading) {
          lastProcessedIndex = -1;
          _lastQuest = null;
          _controller.resetSession();
          return;
        }
        onVocabularyStateChanged(context, state);
      },
      builder: (context, state) {
        if (state is VocabularyLoaded) {
          final current = state.currentQuestOrNull;
          if (current != null) {
            _lastQuest = current;
            _controller.loadQuest(current);
          }
        }

        final quest = (state is VocabularyLoaded)
            ? state.currentQuestOrNull
            : _lastQuest;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
          ]),
          builder: (context, _) {
            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure: state is VocabularyLoaded
                  ? state.isFinalFailure
                  : false,
              showConfetti: showConfettiNotifier.value,
              hasStage2: false,
              onContinue: () {
                CollocationsTtsHelper.stopAll();
                dispatchNextQuestion();
              },
              onHint: () => _controller.activateHint(quest),
              onPause: onGamePaused,
              onResume: onGameResumed,
              customHintText: quest?.hint,
              useScrolling: false,
              disablePadding: true,
              customFeedbackBuilder: (context, feedbackQuest, isCorrect) {
                final isFinal = state is VocabularyLoaded
                    ? state.isFinalFailure
                    : false;
                if (isCorrect != true && !isFinal) return null;
                return CollocationMasteryFeedback(
                  quest: feedbackQuest,
                  primaryColor: theme.primaryColor,
                );
              },
              child: quest == null
                  ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxHeight < 480;

                        return VocabularyScrollbar(
                          controller: _scrollController,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: isCompact ? 8.h : 12.h,
                            ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SpeedChallengeTimer(
                                key: timerKey,
                                durationSeconds: timerSeconds,
                                primaryColor: theme.primaryColor,
                                onTimeUp: () => _handleTimeUp(quest),
                              ),
                              SizedBox(height: isCompact ? 8.h : 12.h),
                              ListenableBuilder(
                                listenable: Listenable.merge([
                                  _controller.poolTiles,
                                  _controller.usedTiles,
                                  _controller.eliminatedHintTiles,
                                  _controller.activeSentenceIndex,
                                  _controller.selectedFirstTile,
                                  _controller.sentence1Locked,
                                  _controller.sentence2Locked,
                                  _controller.comboStreak,
                                  _controller.bestStreak,
                                  _controller.sessionXpBonus,
                                  _controller.flashStatus,
                                  _controller.shakeCount,
                                  _controller.statusBanner,
                                ]),
                                builder: (context, _) {
                                  return CollocationDoubleLockBoard(
                                    quest: quest,
                                    targetPairs: _controller.targetPairs,
                                    poolTiles: _controller.poolTiles.value,
                                    usedTiles: _controller.usedTiles.value,
                                    eliminatedHintTiles:
                                        _controller.eliminatedHintTiles.value,
                                    activeSentenceIndex:
                                        _controller.activeSentenceIndex.value,
                                    selectedFirstTile:
                                        _controller.selectedFirstTile.value,
                                    sentence1Locked:
                                        _controller.sentence1Locked.value,
                                    sentence2Locked:
                                        _controller.sentence2Locked.value,
                                    comboStreak: _controller.comboStreak.value,
                                    bestStreak: _controller.bestStreak.value,
                                    sessionXpBonus:
                                        _controller.sessionXpBonus.value,
                                    flashStatus: _controller.flashStatus.value,
                                    shakeCount: _controller.shakeCount.value,
                                    statusBanner:
                                        _controller.statusBanner.value,
                                    primaryColor: theme.primaryColor,
                                    isCompact: isCompact,
                                    onTapTile: (tile) =>
                                        _controller.onTileTapped(
                                          tile,
                                          quest: quest,
                                          onAllLocked: _handleAllLocked,
                                          onMismatch: (attempt) =>
                                              _handleMismatch(quest, attempt),
                                        ),
                                    onSelectSentence:
                                        _controller.selectSentence,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        );
                      },
                    ),
            );
          },
        );
      },
    );
  }
}

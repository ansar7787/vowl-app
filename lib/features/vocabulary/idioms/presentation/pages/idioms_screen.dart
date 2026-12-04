import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_mastery_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_recall_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_swipe_deck.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery Phase screen for Idioms: "Rapid Idiom Swipe Rush".
class IdiomsScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;
  final Random? cardShuffleRandom;

  const IdiomsScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.idioms,
    this.cardShuffleRandom,
  });

  @override
  State<IdiomsScreen> createState() => _IdiomsScreenState();
}

class _IdiomsScreenState extends State<IdiomsScreen>
    with
        GameScreenMixin<IdiomsScreen>,
        VocabularyGameScreenMixin<IdiomsScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) =>
      context.tr('games.level_complete_caps', fallback: 'LEVEL COMPLETE!');

  late final IdiomsMasteryController _controller;
  final ScrollController _scrollController = ScrollController();
  VocabularyQuest? _lastQuest;

  @override
  void initState() {
    super.initState();
    _controller = IdiomsMasteryController(random: widget.cardShuffleRandom);
    _controller.preWarmTts();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initVocabularyGame();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    if (_lastQuest != null) {
      _controller.loadQuest(_lastQuest!, forceReset: true);
    }
    if (mounted) {
      VocabularyScrollbar.resetOffset(context, _scrollController);
    }
  }

  void _handleCorrectLock() {
    timerKey?.currentState?.stop();
    submitCorrectAnswer();
  }

  void _handleWrongMiss(VocabularyQuest quest) {
    timerKey?.currentState?.stop();
    submitWrongAnswer(quest: quest);
  }

  void _handleTimeUp(VocabularyQuest quest) {
    if (isAnsweredNotifier.value) return;
    _controller.lockOnTimeout();
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        final hintVisibleFromBloc = state is VocabularyLoaded && state.hintUsed;

        final quest = (state is VocabularyLoaded)
            ? state.currentQuestOrNull
            : _lastQuest;
        final totalQuests = (state is VocabularyLoaded) ? state.totalQuests : 1;
        final currentIdx = (state is VocabularyLoaded) ? state.currentIndex : 0;
        final isRecall =
            quest != null &&
            _controller.isRecallQuest(
              currentIndex: currentIdx,
              totalQuests: totalQuests,
              quest: quest,
            );
        final timerSeconds = isRecall
            ? (widget.level >= 100 ? 18 : 22)
            : (widget.level >= 100 ? 11 : 14);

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
                _controller.stopTts();
                VocabularyScrollbar.resetOffset(context, _scrollController);
                dispatchNextQuestion();
              },
              onHint: () => _controller.activateHint(quest),
              onPause: onGamePaused,
              onResume: onGameResumed,
              customHintText: quest?.hint,
              useScrolling: false,
              disablePadding: true,
              customFeedbackBuilder: (context, feedbackQuest, isCorrect) {
                return _buildFeedbackDetails(
                  feedbackQuest,
                  isDark: isDark,
                  primaryColor: theme.primaryColor,
                );
              },
              child: quest == null
                  ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxHeight < 480;
                        final bottomPad = isCompact ? 10.h : 16.h;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                16.w,
                                isCompact ? 8.h : 12.h,
                                16.w,
                                isCompact ? 8.h : 12.h,
                              ),
                              child: SpeedChallengeTimer(
                                key: timerKey,
                                durationSeconds: timerSeconds,
                                primaryColor: theme.primaryColor,
                                onTimeUp: () => _handleTimeUp(quest),
                              ),
                            ),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, deckConstraints) {
                                  return VocabularyScrollbar(
                                    controller: _scrollController,
                                    child: SingleChildScrollView(
                                      controller: _scrollController,
                                      padding: EdgeInsets.fromLTRB(
                                        16.w,
                                        0,
                                        16.w,
                                        bottomPad,
                                      ),
                                      child: ListenableBuilder(
                                        listenable: Listenable.merge([
                                          _controller.currentCardIndex,
                                          _controller.eliminatedIndices,
                                          _controller.comboStreak,
                                          _controller.shakeCount,
                                          _controller.showHintBanner,
                                          _controller.typedAnswer,
                                        ]),
                                        builder: (context, _) {
                                          if (isRecall) {
                                            return IdiomsMasteryRecallCard(
                                              quest: quest,
                                              expectedAnswer: _controller
                                                  .expectedAnswerFor(quest),
                                              typedAnswer:
                                                  _controller.typedAnswer.value,
                                              comboStreak:
                                                  _controller.comboStreak.value,
                                              shakeCount:
                                                  _controller.shakeCount.value,
                                              showHintBanner:
                                                  _controller
                                                      .showHintBanner
                                                      .value ||
                                                  hintVisibleFromBloc,
                                              isAnswered:
                                                  isAnsweredNotifier.value,
                                              isCompact: isCompact,
                                              primaryColor: theme.primaryColor,
                                              onTypedChanged:
                                                  _controller.setTypedAnswer,
                                              onSubmit: () => _controller
                                                  .submitRecallAnswer(
                                                    quest,
                                                    onCorrect:
                                                        _handleCorrectLock,
                                                    onWrong: () =>
                                                        _handleWrongMiss(quest),
                                                  ),
                                              onSpeak: _controller.speak,
                                            );
                                          }
                                          return IdiomsMasterySwipeDeck(
                                            quest: quest,
                                            currentCardIndex: _controller
                                                .currentCardIndex
                                                .value,
                                            eliminatedIndices: _controller
                                                .eliminatedIndices
                                                .value,
                                            remainingCount: _controller
                                                .remainingCount(quest),
                                            comboStreak:
                                                _controller.comboStreak.value,
                                            shakeCount:
                                                _controller.shakeCount.value,
                                            showHintBanner:
                                                _controller
                                                    .showHintBanner
                                                    .value ||
                                                hintVisibleFromBloc,
                                            isAnswered:
                                                isAnsweredNotifier.value,
                                            isCompact: isCompact,
                                            minHeight: max(
                                              0.0,
                                              deckConstraints.maxHeight -
                                                  bottomPad,
                                            ),
                                            primaryColor: theme.primaryColor,
                                            onSwipeLeftPass: () =>
                                                _controller.swipeLeftPass(
                                                  quest,
                                                  onWrongMiss: () =>
                                                      _handleWrongMiss(quest),
                                                ),
                                            onSwipeRightLock: () =>
                                                _controller.swipeRightLock(
                                                  quest,
                                                  onCorrectLock:
                                                      _handleCorrectLock,
                                                  onWrongMiss: () =>
                                                      _handleWrongMiss(quest),
                                                ),
                                            onSpeak: _controller.speak,
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            );
          },
        );
      },
    );
  }

  Widget? _buildFeedbackDetails(
    VocabularyQuest quest, {
    required bool isDark,
    required Color primaryColor,
  }) {
    final literal = quest.literalVsFigurative;
    final nuance = quest.nuanceDifference;
    if ((literal == null || literal.isEmpty) &&
        (nuance == null || nuance.isEmpty)) {
      return null;
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: primaryColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (literal != null && literal.isNotEmpty)
            Text(
              literal,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
                height: 1.4,
                color: isDark ? AppColors.slate200 : AppColors.slate800,
              ),
            ),
          if (nuance != null && nuance.isNotEmpty) ...[
            if (literal != null && literal.isNotEmpty) SizedBox(height: 6.h),
            Text(
              '${context.tr('idioms_game.usage_note', fallback: 'Note')}: $nuance',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: primaryColor,
              ),
            ),
          ],
          SizedBox(height: 8.h),
          IdiomsTranslateBar(
            originalText: [
              if (literal != null && literal.isNotEmpty) literal,
              if (nuance != null && nuance.isNotEmpty) nuance,
            ].join('\n'),
            accentColor: primaryColor,
            label: context.tr(
              'idioms_game.translate_note',
              fallback: 'Translate note',
            ),
          ),
        ],
      ),
    );
  }
}

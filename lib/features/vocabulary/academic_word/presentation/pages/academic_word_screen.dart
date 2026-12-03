import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/academic_word_tts.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_mastery_controller.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_mastery_claim_card.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_mastery_hud_bar.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_mastery_review_panel.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery Phase screen for Academic Word ("Peer Review Blitz").
class AcademicWordScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const AcademicWordScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.academicWord,
  });

  @override
  State<AcademicWordScreen> createState() => _AcademicWordScreenState();
}

class _AcademicWordScreenState extends State<AcademicWordScreen>
    with
        GameScreenMixin<AcademicWordScreen>,
        VocabularyGameScreenMixin<AcademicWordScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  final AcademicWordMasteryController _controller =
      AcademicWordMasteryController();
  late final bool _ownsProgressStore =
      !di.sl.isRegistered<AcademicWordProgressStore>();
  late final AcademicWordProgressStore _progressStore = _ownsProgressStore
      ? AcademicWordProgressStore()
      : di.sl<AcademicWordProgressStore>();
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);
  late ThemeResult _cachedTheme;
  VocabularyQuest? _lastQuest;

  @override
  void initState() {
    super.initState();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    _cachedTheme = LevelThemeHelper.getTheme(
      AcademicWordConstants.category,
      level: widget.level,
    );
    AcademicWordTts.preWarm();
    _progressStore.load();
    initVocabularyGame();
  }

  @override
  void didUpdateWidget(covariant AcademicWordScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      _cachedTheme = LevelThemeHelper.getTheme(
        AcademicWordConstants.category,
        level: widget.level,
      );
    }
  }

  @override
  void dispose() {
    AcademicWordTts.stop();
    _shakeCount.dispose();
    if (_ownsProgressStore) {
      _progressStore.dispose();
    }
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  void _speak(String text) => AcademicWordTts.speak(text);

  @override
  void onQuestionReset() {
    AcademicWordTts.stop();
    _controller.resetForQuestion();
  }

  void _onStateChange(BuildContext context, VocabularyState state) {
    if (state is VocabularyLoading) {
      lastProcessedIndex = -1;
      _lastQuest = null;
      isAnsweredNotifier.value = false;
      isCorrectNotifier.value = null;
      isFirstStagePassedNotifier.value = false;
      AcademicWordTts.stop();
      _controller.resetForQuestion();
      onVocabularyStateChanged(context, state);
      return;
    }
    if (state is VocabularyLoaded) {
      final isNewQuest =
          state.currentIndex != lastProcessedIndex ||
          (isAnsweredNotifier.value && !state.answerStatus.isAnswered);
      if (isNewQuest) {
        _lastQuest = state.currentQuestOrNull;
        if (state.currentIndex != lastProcessedIndex &&
            state.currentQuestOrNull != null) {
          final q = state.currentQuestOrNull!;
          _controller.applyAdaptiveStage1Defaults(
            q,
            isWeakTarget: _progressStore.isWeakWord(q.word ?? ''),
          );
        }
      }
      if (state.hintUsed &&
          !_controller.stage1Locked.value &&
          state.currentQuestOrNull != null) {
        _controller.applyHintElimination(state.currentQuestOrNull!);
      }
    }
    onVocabularyStateChanged(context, state);
  }

  void _handleStage1Tap(int index, VocabularyQuest quest) {
    if (isAnsweredNotifier.value || _controller.stage1Locked.value) return;
    AcademicWordTts.stop();

    final matched = _controller.submitStage1Option(index, quest);
    if (matched) {
      hapticService.success();
      isFirstStagePassedNotifier.value = true;
    } else {
      hapticService.error();
      _shakeCount.value = _shakeCount.value + 1;
      _progressStore.recordMiss(quest.word ?? '', widget.level);
      final selectedWord =
          (quest.options != null && index < quest.options!.length)
          ? quest.options![index]
          : null;
      submitWrongAnswer(quest: quest, userAnswer: selectedWord);
    }
  }

  void _handleStage1BlindSubmit(String typedWord, VocabularyQuest quest) {
    if (isAnsweredNotifier.value || _controller.stage1Locked.value) return;
    AcademicWordTts.stop();
    final matched = _controller.submitStage1Word(typedWord, quest);
    if (matched) {
      hapticService.success();
      isFirstStagePassedNotifier.value = true;
    } else {
      hapticService.error();
      _shakeCount.value = _shakeCount.value + 1;
      _progressStore.recordMiss(quest.word ?? '', widget.level);
      submitWrongAnswer(quest: quest, userAnswer: typedWord);
    }
  }

  void _handleStage2Verdict(bool validSelected, VocabularyQuest quest) {
    if (isAnsweredNotifier.value || !_controller.stage1Locked.value) return;
    AcademicWordTts.stop();

    final passed = _controller.submitStage2Verdict(validSelected, quest);
    if (passed) {
      _progressStore.recordCleanVerdict(
        quest.word ?? '',
        _controller.comboStreak.value,
      );
      submitCorrectAnswer();
    } else {
      _shakeCount.value = _shakeCount.value + 1;
      _progressStore.recordMiss(quest.word ?? '', widget.level);
      submitWrongAnswer(
        quest: quest,
        userAnswer: validSelected ? 'VALID' : 'FLAWED',
      );
    }
  }

  void _handleTimeUp(VocabularyQuest quest) {
    if (isAnsweredNotifier.value) return;
    AcademicWordTts.stop();
    _controller.recordTimeout();
    _shakeCount.value = _shakeCount.value + 1;
    _progressStore.recordMiss(quest.word ?? '', widget.level);
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  void _handleContinue(VocabularyState state) {
    if (state is VocabularyLoaded &&
        !state.isFinalFailure &&
        isCorrectNotifier.value == false) {
      context.read<VocabularyBloc>().add(const RetryCurrentQuestion());
      return;
    }
    dispatchNextQuestion();
  }

  Widget? _buildFeedbackBreakdown(
    BuildContext context,
    VocabularyQuest quest,
    bool? isCorrect,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final claim = _controller.getReviewClaim(quest);
    final showStage2Insight = _controller.answeredInStage2.value;
    final accent = isCorrect == true
        ? AcademicWordPalette.validEmerald
        : _cachedTheme.primaryColor;

    final detailText = showStage2Insight
        ? claim.verdictExplanation
        : (quest.meaningBreakdown ?? quest.usageExample);
    if (detailText == null || detailText.isEmpty) return null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(AcademicWordSpace.tileRadius.r),
        border: Border.all(
          color: accent.withValues(alpha: 0.3),
          width: AcademicWordSpace.borderIdle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            showStage2Insight ? 'Why' : 'Word Note',
            style: AcademicWordType.label(accent),
          ),
          SizedBox(height: 4.h),
          Text(
            detailText,
            style: AcademicWordType.body(
              AcademicWordPalette.primaryText(isDark),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) =>
          curr is VocabularyLoading ||
          vocabularyListenWhen(prev, curr) ||
          (prev is VocabularyLoaded &&
              curr is VocabularyLoaded &&
              prev.hintUsed != curr.hintUsed),
      listener: _onStateChange,
      builder: (context, state) {
        final quest = (state is VocabularyLoaded)
            ? (state.currentQuestOrNull ?? _lastQuest)
            : _lastQuest;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
            _controller.stage1Locked,
            _controller.wrongOptionIndex,
            _controller.eliminatedOptionIndex,
            _controller.stage2Choice,
            _controller.comboStreak,
            _controller.blindRecallMode,
            _controller.listenOnlyMode,
            _progressStore.totalCleanClears,
            _progressStore.weakWords,
            _shakeCount,
          ]),
          builder: (context, _) {
            final customHint = _controller.stage1Locked.value
                ? 'Read the claim carefully for preposition, word-form, or logic errors.'
                : quest?.hint;

            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure: state is VocabularyLoaded
                  ? state.isFinalFailure
                  : false,
              showConfetti: showConfettiNotifier.value,
              hasStage2: true,
              customHintText: customHint,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onHint: () {
                if (quest != null) {
                  _controller.applyHintElimination(quest);
                }
              },
              onContinue: () => _handleContinue(state),
              customFeedbackBuilder: _buildFeedbackBreakdown,
              useScrolling: true,
              disablePadding: true,
              child: quest == null
                  ? VocabularyPhaseShimmer(
                      key: const Key('academic_mastery_shimmer'),
                      primaryColor: _cachedTheme.primaryColor,
                    )
                  : Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AcademicWordConstants.horizontalPadding.w,
                        vertical: 8.h,
                      ),
                      child: ShakeableWrapper(
                        shakeCount: _shakeCount.value,
                        offset: 5.0,
                        duration: const Duration(milliseconds: 280),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AcademicMasteryHudBar(
                              timerKey: timerKey,
                              primaryColor: _cachedTheme.primaryColor,
                              streak: _controller.comboStreak.value,
                              multiplier: _controller.multiplier,
                              rank: _progressStore.rank,
                              onTimeUp: () => _handleTimeUp(quest),
                            ),
                            SizedBox(height: 12.h),
                            AcademicMasteryClaimCard(
                              quest: quest,
                              primaryColor: _cachedTheme.primaryColor,
                              stage1Locked: _controller.stage1Locked.value,
                              isAnswered: isAnsweredNotifier.value,
                              isCorrect: isCorrectNotifier.value,
                              wrongOptionIndex:
                                  _controller.wrongOptionIndex.value,
                              eliminatedOptionIndex:
                                  _controller.eliminatedOptionIndex.value,
                              isWeakTarget: _progressStore.isWeakWord(
                                quest.word ?? '',
                              ),
                              blindRecallMode:
                                  _controller.blindRecallMode.value,
                              listenOnlyMode: _controller.listenOnlyMode.value,
                              onOptionTap: (i) => _handleStage1Tap(i, quest),
                              onToggleBlindRecall:
                                  _controller.toggleBlindRecall,
                              onToggleListenOnly: _controller.toggleListenOnly,
                              onSpeakListenPrompt: () => _speak(
                                (quest.passage ?? '').replaceAll(
                                  '[TARGET]',
                                  'blank',
                                ),
                              ),
                              onSubmitBlindWord: (w) =>
                                  _handleStage1BlindSubmit(w, quest),
                              onSpeakLocked: () => _speak(
                                quest.contextSentence ?? quest.passage ?? '',
                              ),
                            ),
                            if (_controller.stage1Locked.value) ...[
                              SizedBox(height: 12.h),
                              AcademicMasteryReviewPanel(
                                claim: _controller.getReviewClaim(quest),
                                primaryColor: _cachedTheme.primaryColor,
                                isAnswered: isAnsweredNotifier.value,
                                isCorrect: isCorrectNotifier.value,
                                selectedValid: _controller.stage2Choice.value,
                                onVerdict: (valid) =>
                                    _handleStage2Verdict(valid, quest),
                                onSpeakClaim: () => _speak(
                                  _controller
                                      .getReviewClaim(quest)
                                      .claimSentence,
                                ),
                              ),
                            ],
                            SizedBox(height: 24.h),
                          ],
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}

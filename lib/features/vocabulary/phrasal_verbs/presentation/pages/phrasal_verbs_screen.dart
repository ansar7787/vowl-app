import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_mastery_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_feedback_strip.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_socket_stage.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_twin_flip_card.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery phase screen for Phrasal Verbs: Socket Snap & Twin Flip.
class PhrasalVerbsScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const PhrasalVerbsScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.phrasalVerbs,
  });

  @override
  State<PhrasalVerbsScreen> createState() => _PhrasalVerbsScreenState();
}

class _PhrasalVerbsScreenState extends State<PhrasalVerbsScreen>
    with
        GameScreenMixin<PhrasalVerbsScreen>,
        VocabularyGameScreenMixin<PhrasalVerbsScreen> {
  static const int _roundSeconds = 35;

  final PhrasalVerbsVaultStore _vaultStore = const PhrasalVerbsVaultStore();
  late final PhrasalVerbsMasteryController _controller;
  VocabularyQuest? _lastQuest;

  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  void initState() {
    super.initState();
    _controller = PhrasalVerbsMasteryController();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    initGameLifecycle();
    initVocabularyGame();
    if (di.sl.isRegistered<TtsService>()) {
      try {
        unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    _controller.onQuestionReset();
  }

  void _speak(String text) {
    if (text.trim().isEmpty) return;
    if (di.sl.isRegistered<TtsService>()) {
      try {
        di.sl<TtsService>().speak(text);
      } catch (_) {}
    }
  }

  void _handleStage1Submit(String picked, VocabularyQuest quest) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    final expected = (quest.correctAnswer ?? '').trim();
    final isMatch = picked.trim().toLowerCase() == expected.toLowerCase();

    if (isMatch) {
      hapticService.selection();
      _controller.recordStage1Success(picked);
      isFirstStagePassedNotifier.value = true;
    } else {
      _controller.selectedParticle.value = picked;
      _controller.recordMistake();
      _recordVaultMistake(quest);
      submitWrongAnswer(quest: quest, userAnswer: picked);
    }
  }

  void _recordVaultMistake(VocabularyQuest quest) {
    final phrase = '${quest.word ?? ''} ${quest.correctAnswer ?? ''}'.trim();
    if (phrase.isEmpty) return;
    _vaultStore.recordTrickyVerb(
      phrase: phrase,
      clue: quest.synonyms?.isNotEmpty == true ? quest.synonyms!.first : '',
      example: quest.usageExample ?? quest.textToSpeak ?? '',
      level: widget.level,
    );
  }

  void _handleStage2Submit(String choice, VocabularyQuest quest) {
    if (isAnsweredNotifier.value) return;
    final isMatch =
        choice.trim().toLowerCase() ==
        _controller.stage2CorrectOption.value.trim().toLowerCase();

    if (isMatch) {
      _controller.recordStage2Win(choice);
      _vaultStore.markMastered(
        '${quest.word ?? ''} ${quest.correctAnswer ?? ''}',
      );
      submitCorrectAnswer();
    } else {
      _controller.recordStage2Loss(choice);
      _recordVaultMistake(quest);
      submitWrongAnswer(quest: quest, userAnswer: choice);
    }
  }

  void _handleContinue(VocabularyState state) {
    final quest = state is VocabularyLoaded ? state.currentQuestOrNull : null;
    if (state is VocabularyLoaded &&
        !state.isFinalFailure &&
        isCorrectNotifier.value == false) {
      _controller.resetForRetry(quest);
      context.read<VocabularyBloc>().add(const RetryCurrentQuestion());
    } else {
      dispatchNextQuestion();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);

    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) =>
          vocabularyListenWhen(prev, curr) || curr is VocabularyLoading,
      listener: (context, state) {
        if (state is VocabularyLoading) {
          lastProcessedIndex = -1;
          _lastQuest = null;
          isAnsweredNotifier.value = false;
          isCorrectNotifier.value = null;
          isFirstStagePassedNotifier.value = false;
          _controller.onQuestionReset();
          _controller.comboStreak.value = 0;
          return;
        }
        onVocabularyStateChanged(context, state);
      },
      builder: (context, state) {
        final isLoaded = state is VocabularyLoaded;
        if (isLoaded && state.currentQuestOrNull != null) {
          _lastQuest = state.currentQuestOrNull;
        }
        final quest = isLoaded
            ? (state.currentQuestOrNull ?? _lastQuest)
            : _lastQuest;
        if (quest != null) {
          _controller.prepareForQuest(quest);
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
            isFirstStagePassedNotifier,
            _controller.selectedParticle,
            _controller.stage2Selected,
            _controller.comboStreak,
            _controller.shakeCount,
            _controller.blindRecallMode,
          ]),
          builder: (context, _) {
            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure: isLoaded ? state.isFinalFailure : false,
              showConfetti: showConfettiNotifier.value,
              hasStage2: true,
              useScrolling: true,
              disablePadding: false,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onContinue: () => _handleContinue(state),
              onHint: () {},
              customFeedbackBuilder: (context, activeQuest, isRight) {
                return MasteryFeedbackStrip(
                  quest: activeQuest,
                  accentColor: isRight == true
                      ? AppColors.emerald500
                      : theme.primaryColor,
                  onSpeak: _speak,
                );
              },
              child: !isLoaded || quest == null
                  ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
                  : ShakeableWrapper(
                      shakeCount: _controller.shakeCount.value,
                      offset: 4,
                      duration: const Duration(milliseconds: 240),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Countdown timer gated strictly on VocabularyLoaded
                            SpeedChallengeTimer(
                              key: timerKey,
                              durationSeconds: _roundSeconds,
                              primaryColor: theme.primaryColor,
                              onTimeUp: () {
                                if (!mounted || isAnsweredNotifier.value) {
                                  return;
                                }
                                _controller.recordMistake();
                                _recordVaultMistake(quest);
                                submitWrongAnswer(
                                  quest: quest,
                                  userAnswer: 'TIME_UP',
                                );
                              },
                            ),
                            SizedBox(height: 14.h),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: !isFirstStagePassedNotifier.value
                                  ? MasterySocketStage(
                                      key: ValueKey('stage1_${quest.id}'),
                                      quest: quest,
                                      selectedParticle:
                                          _controller.selectedParticle.value,
                                      comboStreak:
                                          _controller.comboStreak.value,
                                      hintUsed: state.hintUsed,
                                      blindRecallMode:
                                          _controller.blindRecallMode.value,
                                      isAnswered: isAnsweredNotifier.value,
                                      isCorrect: isCorrectNotifier.value,
                                      primaryColor: theme.primaryColor,
                                      onParticleSubmit: (picked) =>
                                          _handleStage1Submit(picked, quest),
                                      onToggleBlindRecall:
                                          _controller.toggleBlindRecall,
                                      onListenSentence: () => _speak(
                                        quest.textToSpeak ??
                                            quest.usageExample ??
                                            '${quest.word ?? ''} ${quest.correctAnswer ?? ''}',
                                      ),
                                    )
                                  : MasteryTwinFlipCard(
                                      key: ValueKey('stage2_${quest.id}'),
                                      quest: quest,
                                      lockedPhrase:
                                          '${quest.word ?? ''} ${quest.correctAnswer ?? ''}'
                                              .trim(),
                                      prompt: _controller.stage2Prompt.value,
                                      options: _controller.stage2Options.value,
                                      selectedChoice:
                                          _controller.stage2Selected.value,
                                      primaryColor: theme.primaryColor,
                                      onSelectChoice: (choice) =>
                                          _handleStage2Submit(choice, quest),
                                      onSpeak: _speak,
                                    ),
                            ),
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

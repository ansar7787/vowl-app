import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/instruction_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_weak_pairs_store.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/mastery_pole_header_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/mastery_swipe_stack_deck.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';

/// Mastery Phase Screen for Contextual Usage: "Dual-Pole Context Swipe Stack".
///
/// Timed high-stakes arcade challenge with zero rule scaffolding on poles.
/// Learners swipe or tap two independent context cards per quest before the
/// timer expires to build combo streaks and earn stars.
class ContextualUsageScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const ContextualUsageScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.contextualUsage,
  });

  @override
  State<ContextualUsageScreen> createState() => _ContextualUsageScreenState();
}

class _ContextualUsageScreenState extends State<ContextualUsageScreen>
    with
        GameScreenMixin<ContextualUsageScreen>,
        VocabularyGameScreenMixin<ContextualUsageScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => context.tr(
    'contextual_usage_ui.level_complete',
    fallback: 'Level Complete',
  );

  final ValueNotifier<int> _cardIndexNotifier = ValueNotifier(0);
  final ValueNotifier<int> _comboStreakNotifier = ValueNotifier(0);
  final ValueNotifier<int> _shakeCountNotifier = ValueNotifier(0);
  final ValueNotifier<bool> _audioFirstNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _audioRevealedNotifier = ValueNotifier(false);
  final ContextualUsageWeakPairsStore _weakPairsStore =
      ContextualUsageWeakPairsStore();
  VocabularyQuest? _lastQuest;
  bool _wasLoaded = false;

  @override
  void initState() {
    super.initState();
    timerKey = GlobalKey<SpeedChallengeTimerState>();
    preWarmContextTts(locale: 'en-US');
    initGameLifecycle();
    initVocabularyGame();
  }

  @override
  void dispose() {
    TtsSpeakerButtonWidget.stopAll();
    _cardIndexNotifier.dispose();
    _comboStreakNotifier.dispose();
    _shakeCountNotifier.dispose();
    _audioFirstNotifier.dispose();
    _audioRevealedNotifier.dispose();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    _cardIndexNotifier.value = 0;
    _audioRevealedNotifier.value = false;
  }

  void _speakMasterySentence(String sentence) {
    if (!di.sl.isRegistered<TtsService>()) return;
    final clean = sentence.replaceAll(RegExp(r'_+'), ' blank ');
    if (clean.trim().isEmpty) return;
    try {
      TtsSpeakerButtonWidget.stopAll();
      di.sl<TtsService>().speak(clean);
    } catch (_) {}
  }

  void _onBlocStateChanged(BuildContext context, VocabularyState state) {
    if (state is VocabularyLoading) {
      lastProcessedIndex = -1;
      _lastQuest = null;
      _wasLoaded = false;
      _cardIndexNotifier.value = 0;
      _comboStreakNotifier.value = 0;
      _audioRevealedNotifier.value = false;
      timerKey?.currentState?.stop();
      onVocabularyStateChanged(context, state);
      return;
    }
    if (state is VocabularyLoaded && !_wasLoaded) {
      _wasLoaded = true;
      _lastQuest = state.currentQuestOrNull ?? _lastQuest;
      _cardIndexNotifier.value = 0;
      _comboStreakNotifier.value = 0;
      timerKey?.currentState?.start();
    } else if (state is VocabularyLoaded) {
      _lastQuest = state.currentQuestOrNull ?? _lastQuest;
    } else if (state is! VocabularyLoaded) {
      _wasLoaded = false;
    }
    onVocabularyStateChanged(context, state);
  }

  List<_SwipeCardData> _cardsForQuest(VocabularyQuest quest) {
    final opts = quest.options ?? const [];
    final defaultAnswer = opts.isNotEmpty ? opts.first : (quest.word ?? '');
    final card1Answer = quest.correctAnswer ?? defaultAnswer;
    final card1Sentence = quest.prompt ?? quest.instruction;
    final card2Sentence = quest.usageExample;
    final card2Answer = quest.clueType;

    if (card2Sentence != null &&
        card2Sentence.isNotEmpty &&
        card2Answer != null &&
        card2Answer.isNotEmpty) {
      return [
        _SwipeCardData(sentence: card1Sentence, expectedPole: card1Answer),
        _SwipeCardData(sentence: card2Sentence, expectedPole: card2Answer),
      ];
    }
    return [_SwipeCardData(sentence: card1Sentence, expectedPole: card1Answer)];
  }

  void _handleChoice(VocabularyQuest quest, String choice) {
    if (isAnsweredNotifier.value) return;

    final cards = _cardsForQuest(quest);
    final idx = _cardIndexNotifier.value.clamp(0, cards.length - 1);
    final active = cards[idx];
    final isCorrect =
        choice.trim().toLowerCase() == active.expectedPole.trim().toLowerCase();

    if (!isCorrect) {
      TtsSpeakerButtonWidget.stopAll();
      _comboStreakNotifier.value = 0;
      _shakeCountNotifier.value = _shakeCountNotifier.value + 1;
      timerKey?.currentState?.stop();
      _recordMasteryMistake(quest, active);
      submitWrongAnswer(quest: quest, userAnswer: choice);
      return;
    }

    _comboStreakNotifier.value = _comboStreakNotifier.value + 1;
    if (idx < cards.length - 1) {
      TtsSpeakerButtonWidget.stopAll();
      hapticService.selection();
      _audioRevealedNotifier.value = false;
      _cardIndexNotifier.value = idx + 1;
      if (_audioFirstNotifier.value) {
        _speakMasterySentence(cards[idx + 1].sentence);
      }
      return;
    }

    TtsSpeakerButtonWidget.stopAll();
    timerKey?.currentState?.stop();
    if (_comboStreakNotifier.value >= 2) {
      showConfettiNotifier.value = true;
    }
    submitCorrectAnswer();
  }

  void _recordMasteryMistake(VocabularyQuest quest, _SwipeCardData active) {
    final pair = (quest.options ?? const []).isNotEmpty
        ? quest.options!
        : <String>[?quest.word, ?quest.antonym];
    final tip = quest.nuanceDifference ?? quest.explanation ?? '';
    final example = active.sentence.replaceAll(
      RegExp(r'_+'),
      active.expectedPole,
    );
    _weakPairsStore.recordMistake(
      wordPair: pair,
      tip: tip,
      exampleSentence: example,
    );
  }

  void _handleTimeUp(VocabularyQuest quest) {
    if (!mounted || isAnsweredNotifier.value) return;
    TtsSpeakerButtonWidget.stopAll();
    final cards = _cardsForQuest(quest);
    final idx = _cardIndexNotifier.value.clamp(0, cards.length - 1);
    _recordMasteryMistake(quest, cards[idx]);
    _comboStreakNotifier.value = 0;
    _shakeCountNotifier.value = _shakeCountNotifier.value + 1;
    submitWrongAnswer(quest: quest, userAnswer: 'TIME_UP');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);

    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) =>
          curr is VocabularyLoading || vocabularyListenWhen(prev, curr),
      listener: _onBlocStateChanged,
      builder: (context, state) {
        if (state is VocabularyLoaded && state.currentQuestOrNull != null) {
          _lastQuest = state.currentQuestOrNull;
        }
        final quest = state is VocabularyLoaded
            ? (state.currentQuestOrNull ?? _lastQuest)
            : _lastQuest;
        final hintUsed = state is VocabularyLoaded ? state.hintUsed : false;

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
            _cardIndexNotifier,
            _comboStreakNotifier,
            _shakeCountNotifier,
            _audioFirstNotifier,
            _audioRevealedNotifier,
          ]),
          builder: (context, _) {
            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              isAnswered: isAnsweredNotifier.value,
              isCorrect: isCorrectNotifier.value,
              isFinalFailure: state is VocabularyLoaded && state.isFinalFailure,
              showConfetti: showConfettiNotifier.value,
              hasStage2: false,
              useScrolling: true,
              disablePadding: true,
              onPause: onGamePaused,
              onResume: onGameResumed,
              onContinue: () {
                TtsSpeakerButtonWidget.stopAll();
                dispatchNextQuestion();
              },
              customFeedbackBuilder: (_, q, _) {
                final nuance = q.nuanceDifference;
                if (nuance == null || nuance.isEmpty) return null;
                return Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withValues(
                        alpha: isDark ? 0.16 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          nuance,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: ContextualUsageTokens.body(
                            isDark ? Colors.white : AppColors.slate900,
                            weight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        ContextTranslateBar(
                          key: ValueKey('mastery_feedback_translate_${q.id}'),
                          originalText: nuance,
                          accentColor: theme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: quest == null
                  ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
                  : _buildArenaBody(
                      quest: quest,
                      primaryColor: theme.primaryColor,
                      isDark: isDark,
                      hintUsed: hintUsed,
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildArenaBody({
    required VocabularyQuest quest,
    required Color primaryColor,
    required bool isDark,
    required bool hintUsed,
  }) {
    final cards = _cardsForQuest(quest);
    final cardIdx = _cardIndexNotifier.value.clamp(0, cards.length - 1);
    final activeCard = cards[cardIdx];
    final opts = quest.options ?? const [];
    final leftPole = opts.isNotEmpty ? opts[0] : (quest.word ?? 'Option A');
    final rightPole = opts.length > 1 ? opts[1] : (quest.antonym ?? 'Option B');
    final instruction = InstructionHelper.getInstruction(quest);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            instruction.isNotEmpty
                ? instruction
                : context.tr(
                    'contextual_usage_ui.mastery_instruction_fallback',
                    fallback: 'Swipe toward the word that fits best.',
                  ),
            textAlign: TextAlign.center,
            softWrap: true,
            style: ContextualUsageTokens.body(
              isDark ? Colors.white70 : AppColors.slate700,
              weight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 12.h),
          MasteryPoleHeaderBar(
            timerKey: timerKey,
            primaryColor: primaryColor,
            comboStreak: _comboStreakNotifier.value,
            cardIndex: cardIdx,
            totalCards: cards.length,
            leftPole: leftPole,
            rightPole: rightPole,
            isInteractive: !isAnsweredNotifier.value,
            isDark: isDark,
            audioFirst: _audioFirstNotifier.value,
            onToggleAudioFirst: () {
              final next = !_audioFirstNotifier.value;
              _audioFirstNotifier.value = next;
              _audioRevealedNotifier.value = false;
              if (next) {
                _speakMasterySentence(activeCard.sentence);
              }
            },
            onTimeUp: () => _handleTimeUp(quest),
            onPoleTapped: (pole) => _handleChoice(quest, pole),
          ),
          SizedBox(height: 18.h),
          MasterySwipeStackDeck(
            sentence: activeCard.sentence,
            hasNextCard: cardIdx < cards.length - 1,
            leftPole: leftPole,
            rightPole: rightPole,
            evidenceWords: quest.evidenceWords ?? const [],
            hintUsed: hintUsed,
            isLocked: isAnsweredNotifier.value,
            shakeCount: _shakeCountNotifier.value,
            primaryColor: primaryColor,
            isDark: isDark,
            cardKeyId: '${quest.id}_$cardIdx',
            registerLevel: quest.academicField,
            audioHidden:
                _audioFirstNotifier.value && !_audioRevealedNotifier.value,
            onRevealAndSpeak: () {
              _speakMasterySentence(activeCard.sentence);
              _audioRevealedNotifier.value = true;
            },
            onSwiped: (pole) => _handleChoice(quest, pole),
          ),
          SizedBox(height: 18.h),
        ],
      ),
    );
  }
}

class _SwipeCardData {
  final String sentence;
  final String expectedPole;

  const _SwipeCardData({required this.sentence, required this.expectedPole});
}

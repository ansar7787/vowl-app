import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/layout/vocabulary_base_layout.dart';
import 'package:vowl/features/vocabulary/presentation/mixins/vocabulary_game_screen_mixin.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/features/vocabulary/word_formation/data/services/word_formation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_morph_launcher.dart';
import 'package:vowl/features/vocabulary/word_formation/presentation/widgets/word_formation_sentence_slot.dart';

/// Mastery Phase Screen for Word Formation: Spatial 4-Way Morph Rush.
class WordFormationScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const WordFormationScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.wordFormation,
  });

  @override
  State<WordFormationScreen> createState() => _WordFormationScreenState();
}

class _WordFormationScreenState extends State<WordFormationScreen>
    with
        GameScreenMixin<WordFormationScreen>,
        VocabularyGameScreenMixin<WordFormationScreen> {
  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => 'MASTERY COMPLETE!';

  bool get isAnswered => isAnsweredNotifier.value;
  bool? get isCorrect => isCorrectNotifier.value;
  bool get showConfetti => showConfettiNotifier.value;

  int _shakeCount = 0;
  String? _selectedDirection;
  int _lastProcessedIndex = -1;
  int _comboStreak = 0;
  final Set<String> _missedQuestIds = <String>{};
  final Set<String> _dueReviewRoots = <String>{};

  static const int _maxTimeSeconds = 6;
  final ScrollController _scrollController = ScrollController();
  Timer? _countdownTimer;
  int _secondsRemaining = _maxTimeSeconds;
  VocabularyQuest? _activeQuest;
  VocabularyQuest? _lastQuest;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    initGameLifecycle();
    initVocabularyGame();
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _countdownTimer?.cancel();
    TtsSpeakerButtonWidget.stopAll();
    disposeVocabularyGame();
    super.dispose();
  }

  @override
  void onGamePaused() {
    super.onGamePaused();
    _isPaused = true;
    _countdownTimer?.cancel();
    TtsSpeakerButtonWidget.stopAll();
  }

  @override
  void onGameResumed() {
    super.onGameResumed();
    _isPaused = false;
    if (!isAnswered &&
        _secondsRemaining > 0 &&
        mounted &&
        _activeQuest != null) {
      _startTimer(_activeQuest!, resetSeconds: false);
    }
  }

  @override
  void onQuestionReset() {
    _countdownTimer?.cancel();
    TtsSpeakerButtonWidget.stopAll();
    final isRevenge =
        _activeQuest != null &&
        (_missedQuestIds.contains(_activeQuest!.id) ||
            _dueReviewRoots.contains(
              _activeQuest!.rootWord ?? _activeQuest!.word ?? '',
            ));
    _secondsRemaining = isRevenge ? 8 : _maxTimeSeconds;
    setState(() => _selectedDirection = null);
  }

  void _startTimer(VocabularyQuest quest, {bool resetSeconds = true}) {
    _countdownTimer?.cancel();
    final root = quest.rootWord ?? quest.word ?? '';
    final isRevenge =
        _missedQuestIds.contains(quest.id) || _dueReviewRoots.contains(root);
    final timeLimit = isRevenge ? 8 : _maxTimeSeconds;
    if (resetSeconds) _secondsRemaining = timeLimit;
    if (root.isNotEmpty) {
      WordFormationMistakeVault().isReviewDue(root).then((due) {
        if (due && mounted) setState(() => _dueReviewRoots.add(root));
      });
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || isAnswered) {
        timer.cancel();
        return;
      }
      if (_isPaused) return;
      if (ModalRoute.of(context)?.isCurrent != true) return;
      if (_secondsRemaining > 1) {
        setState(() => _secondsRemaining--);
        if (_secondsRemaining <= 2) di.sl<HapticService>().light();
      } else {
        timer.cancel();
        _missedQuestIds.add(quest.id);
        WordFormationMistakeVault().recordMistake(root);
        setState(() {
          _secondsRemaining = 0;
          _shakeCount++;
        });
        _comboStreak = 0;
        di.sl<HapticService>().error();
        submitWrongAnswer(quest: quest, userAnswer: 'TIME_OUT');
      }
    });
  }

  String _directionFromIndex(int? index) {
    const dirs = ['north', 'east', 'south', 'west'];
    return (index != null && index >= 0 && index < dirs.length)
        ? dirs[index]
        : 'north';
  }

  void _onDirectionSelected(
    String direction,
    VocabularyQuest quest,
    List<String> options,
    int? correctIndex,
  ) {
    if (isAnswered) return;
    _countdownTimer?.cancel();

    final targetDirection = _directionFromIndex(correctIndex);
    final isMatch = direction == targetDirection;
    final selectedIdx = ['north', 'east', 'south', 'west'].indexOf(direction);
    final selectedWord = (selectedIdx >= 0 && selectedIdx < options.length)
        ? options[selectedIdx]
        : '';

    setState(() {
      _selectedDirection = direction;
      if (!isMatch) _shakeCount++;
    });

    final root = quest.rootWord ?? quest.word ?? '';
    if (isMatch) {
      _missedQuestIds.remove(quest.id);
      _dueReviewRoots.remove(root);
      WordFormationMistakeVault().recordSuccess(root);
      _comboStreak++;
      submitCorrectAnswer();
      final sentence = quest.sentence ?? quest.contextSentence ?? '';
      final target = quest.targetWord ?? quest.correctAnswer ?? selectedWord;
      if (sentence.isNotEmpty && target.isNotEmpty) {
        di.sl<TtsService>().speak(sentence.replaceAll('_______', target));
      }
    } else {
      _missedQuestIds.add(quest.id);
      WordFormationMistakeVault().recordMistake(root);
      _comboStreak = 0;
      submitWrongAnswer(quest: quest, userAnswer: selectedWord);
    }
  }

  Widget _buildSpeedArenaBar(Color primaryColor, bool isRevenge) {
    final timeLimit = isRevenge ? 8 : _maxTimeSeconds;
    final isDanger = _secondsRemaining <= 2;
    final activeColor = isDanger
        ? AppColors.gameIncorrect
        : (isRevenge ? const Color(0xFFF59E0B) : primaryColor);

    return Container(
      margin: EdgeInsets.only(top: 4.h, bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: activeColor.withValues(
          alpha: isDanger ? 0.12 : (isRevenge ? 0.14 : 0.08),
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: activeColor.withValues(
            alpha: isDanger ? 0.4 : (isRevenge ? 0.45 : 0.22),
          ),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, color: activeColor, size: 14.r),
          SizedBox(width: 4.w),
          Text(
            isRevenge ? 'REVENGE ROUND' : 'SPEED ARENA',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: activeColor,
              letterSpacing: 0.6,
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            width: 1.w,
            height: 12.h,
            color: activeColor.withValues(alpha: 0.25),
          ),
          SizedBox(width: 8.w),
          Icon(Icons.timer_rounded, color: activeColor, size: 13.r),
          SizedBox(width: 3.w),
          Text(
            '${_secondsRemaining}s',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.sp,
              fontWeight: FontWeight.w800,
              color: activeColor,
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: LinearProgressIndicator(
                value: (_secondsRemaining / timeLimit).clamp(0.0, 1.0),
                minHeight: 5.5.h,
                backgroundColor: primaryColor.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(activeColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);
    final primaryColor = theme.primaryColor;

    return BlocConsumer<VocabularyBloc, VocabularyState>(
      listenWhen: (prev, curr) =>
          curr is VocabularyLoading || vocabularyListenWhen(prev, curr),
      listener: (context, state) {
        if (state is VocabularyLoading) {
          _lastProcessedIndex = -1;
          _lastQuest = null;
          _activeQuest = null;
          _selectedDirection = null;
          _comboStreak = 0;
          _countdownTimer?.cancel();
        }
        onVocabularyStateChanged(context, state);
      },
      builder: (context, state) {
        if (state is VocabularyLoaded) {
          _lastQuest = state.currentQuestOrNull ?? _lastQuest;
        }

        final quest =
            (state is VocabularyLoaded ? state.currentQuestOrNull : null) ??
            _lastQuest;

        if (quest != null) {
          _activeQuest = quest;
          if (state is VocabularyLoaded &&
              state.currentIndex != _lastProcessedIndex) {
            _lastProcessedIndex = state.currentIndex;
            _selectedDirection = null;
            _startTimer(quest);
          }
        }

        final options = quest?.options ?? [];
        final rootWord = quest?.rootWord ?? quest?.word ?? 'ROOT';
        final sentence =
            quest?.sentence ??
            quest?.contextSentence ??
            'Complete the sentence with _______';
        final targetWord = quest?.targetWord ?? quest?.correctAnswer ?? '';
        final correctIndex = quest?.correctAnswerIndex;
        final correctDir = _directionFromIndex(correctIndex);
        const roles = ['Noun', 'Adjective', 'Adverb', 'Opposite'];
        final targetRoleName =
            (correctIndex != null &&
                correctIndex >= 0 &&
                correctIndex < roles.length)
            ? roles[correctIndex]
            : 'Opposite';

        final northWord = options.isNotEmpty ? options[0] : '${rootWord}_NOUN';
        final eastWord = options.length > 1 ? options[1] : '${rootWord}_ADJ';
        final southWord = options.length > 2 ? options[2] : '${rootWord}_ADV';
        final westWord = options.length > 3 ? options[3] : '${rootWord}_OPP';

        return ListenableBuilder(
          listenable: Listenable.merge([
            isAnsweredNotifier,
            isCorrectNotifier,
            showConfettiNotifier,
          ]),
          builder: (context, _) {
            final isAns = isAnsweredNotifier.value;
            final isCorr = isCorrectNotifier.value;
            final confetti = showConfettiNotifier.value;
            final isRevenge =
                quest != null &&
                (_missedQuestIds.contains(quest.id) ||
                    _dueReviewRoots.contains(rootWord));

            return VocabularyBaseLayout(
              gameType: widget.gameType,
              level: widget.level,
              onPause: onGamePaused,
              onResume: onGameResumed,
              disablePadding: true,
              isAnswered: isAns,
              isCorrect: isCorr,
              isFinalFailure: state is VocabularyLoaded
                  ? state.isFinalFailure
                  : false,
              showConfetti: confetti,
              onContinue: () {
                _countdownTimer?.cancel();
                TtsSpeakerButtonWidget.stopAll();
                final cur = context.read<VocabularyBloc>().state;
                final isFinal =
                    cur is VocabularyLoaded &&
                    (cur.isFinalFailure || cur.livesRemaining <= 0);

                if (isCorr == false && !isFinal && quest != null) {
                  isAnsweredNotifier.value = false;
                  isCorrectNotifier.value = null;
                  setState(() => _selectedDirection = null);
                  _startTimer(quest);
                } else {
                  dispatchNextQuestion();
                }
              },
              onHint: quest == null
                  ? null
                  : () {
                      di.sl<TtsService>().speak(
                        targetWord.isNotEmpty ? targetWord : rootWord,
                      );
                    },
              customHintText: isRevenge
                  ? 'Spaced Review: Focus on the root word!'
                  : null,
              child: quest == null
                  ? VocabularyPhaseShimmer(primaryColor: primaryColor)
                  : Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Column(
                        children: [
                          Expanded(
                            child: VocabularyScrollbar(
                              controller: _scrollController,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(),
                                child: Column(
                                  children: [
                                    SizedBox(height: 20.h),
                                    _buildSpeedArenaBar(primaryColor, isRevenge),
                                    SizedBox(height: 16.h),
                                    WordFormationSentenceSlot(
                                      sentence: sentence,
                                      formedWord: isAns && isCorr == true
                                          ? targetWord
                                          : null,
                                      rootWord: rootWord,
                                      targetRole: targetRoleName,
                                      roleClue: quest.hint,
                                      isAnswered: isAns,
                                      isCorrect: isCorr,
                                      primaryColor: primaryColor,
                                      shakeCount: _shakeCount,
                                    ),
                                    SizedBox(height: 18.h),
                                    WordFormationMorphLauncher(
                                      northWord: northWord,
                                      eastWord: eastWord,
                                      southWord: southWord,
                                      westWord: westWord,
                                      selectedDirection: _selectedDirection,
                                      correctDirection: isAns ? correctDir : null,
                                      isAnswered: isAns,
                                      primaryColor: primaryColor,
                                      comboStreak: _comboStreak,
                                      onDirectionSelected: (dir) =>
                                          _onDirectionSelected(
                                            dir,
                                            quest,
                                            options,
                                            correctIndex,
                                          ),
                                    ),
                                    SizedBox(height: 16.h),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}

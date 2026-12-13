import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/mixins/game_screen_mixin.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/layout/elite_base_layout.dart';
import 'package:vowl/features/elite_mastery/presentation/mixins/elite_mastery_game_screen_mixin.dart';
import '../controllers/story_builder_controller.dart';
import '../widgets/story_mastery_body.dart';

/// Fresh Mastery Phase screen for Story Builder ("Live Story Stitch + Voice Finale").
class StoryBuilderScreen extends StatefulWidget {
  final int level;
  final GameSubtype gameType;

  const StoryBuilderScreen({
    super.key,
    required this.level,
    this.gameType = GameSubtype.storyBuilder,
  });

  @override
  State<StoryBuilderScreen> createState() => _StoryBuilderScreenState();
}

class _StoryBuilderScreenState extends State<StoryBuilderScreen>
    with
        GameScreenMixin<StoryBuilderScreen>,
        EliteMasteryGameScreenMixin<StoryBuilderScreen> {
  final ScrollController _scrollController = ScrollController();

  final ValueNotifier<List<int>> _stitchedIndices = ValueNotifier(const []);
  final ValueNotifier<int?> _brokenSeamIndex = ValueNotifier(null);
  final ValueNotifier<int> _comboStreak = ValueNotifier(0);
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> _hintLockedSlot0 = ValueNotifier(false);

  int _activeQuestIndex = -1;
  bool _hintAppliedForQuest = false;
  bool _hadMistakeOnQuest = false;

  @override
  GameSubtype get gameType => widget.gameType;

  @override
  int get level => widget.level;

  @override
  String getCompletionTitle(BuildContext context) => 'LEVEL COMPLETE!';

  @override
  void initState() {
    super.initState();
    timerKey = GlobalKey();
    initGameLifecycle();
    initEliteMasteryGame();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    final state = context.read<EliteMasteryBloc>().state;
    if (state is EliteMasteryLoaded) {
      _activeQuestIndex = state.currentIndex;
      handleStateUpdate(
        currentIndex: state.currentIndex,
        livesRemaining: state.livesRemaining,
        isAnswered: state.answerStatus.isAnswered,
        isCorrect: state.answerStatus.asBoolOrNull,
      );
    }
  }

  @override
  void dispose() {
    _stitchedIndices.dispose();
    _brokenSeamIndex.dispose();
    _comboStreak.dispose();
    _shakeCount.dispose();
    _hintLockedSlot0.dispose();
    _scrollController.dispose();
    disposeEliteMasteryGame();
    super.dispose();
  }

  @override
  void onQuestionReset() {
    final blocState = context.read<EliteMasteryBloc>().state;
    final currentIdx = blocState is EliteMasteryLoaded
        ? blocState.currentIndex
        : -1;
    final isSameQuestionRetry =
        currentIdx == _activeQuestIndex && _activeQuestIndex >= 0;

    if (isSameQuestionRetry) {
      if (_hintLockedSlot0.value &&
          blocState is EliteMasteryLoaded &&
          StoryBuilderController.isValidMasteryQuest(blocState.currentQuest)) {
        _stitchedIndices.value = [blocState.currentQuest.correctOrder!.first];
      } else {
        _stitchedIndices.value = const [];
      }
      return;
    }

    if (_activeQuestIndex >= 0) {
      soundService.stopTts();
      soundService.stopAudio();
    }
    _activeQuestIndex = currentIdx;
    _hintAppliedForQuest = false;
    _hadMistakeOnQuest = false;
    _hintLockedSlot0.value = false;
    _brokenSeamIndex.value = null;
    _stitchedIndices.value = const [];
  }

  void _onCardTap(int sentenceIdx) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    if (_stitchedIndices.value.contains(sentenceIdx)) return;

    hapticService.selection();
    _brokenSeamIndex.value = null;
    _stitchedIndices.value = [..._stitchedIndices.value, sentenceIdx];
  }

  void _onPopFromPosition(int pos) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    if (pos < 0 || pos >= _stitchedIndices.value.length) return;
    if (_hintLockedSlot0.value && pos == 0) return;

    hapticService.selection();
    _brokenSeamIndex.value = null;
    _stitchedIndices.value = StoryBuilderController.removeAtPosition(
      _stitchedIndices.value,
      pos,
    );
  }

  void _applyHintAutoLock(EliteMasteryQuest quest) {
    if (_hintAppliedForQuest ||
        isAnsweredNotifier.value ||
        isFirstStagePassedNotifier.value) {
      return;
    }
    _hintAppliedForQuest = true;
    if (!StoryBuilderController.isValidMasteryQuest(quest)) return;

    final firstIdx = quest.correctOrder!.first;
    final rest = _stitchedIndices.value.where((i) => i != firstIdx).toList();
    _hintLockedSlot0.value = true;
    _brokenSeamIndex.value = null;
    _stitchedIndices.value = [firstIdx, ...rest];
  }

  void _submitStitch(EliteMasteryQuest quest) {
    if (!StoryBuilderController.isValidMasteryQuest(quest)) return;
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;

    final current = _stitchedIndices.value;
    if (current.length != quest.sentences!.length) return;

    if (StoryBuilderController.isStitchCorrect(current, quest.correctOrder)) {
      timerKey?.currentState?.stop();
      hapticService.success();
      if (!_hadMistakeOnQuest) {
        _comboStreak.value = _comboStreak.value + 1;
      }
      _brokenSeamIndex.value = null;
      isFirstStagePassedNotifier.value = true;
      _scrollToBottom();
    } else {
      _hadMistakeOnQuest = true;
      _comboStreak.value = 0;
      _shakeCount.value++;
      _brokenSeamIndex.value = StoryBuilderController.findFirstBrokenSeam(
        current,
        quest.correctOrder,
      );
      submitWrongAnswer(
        quest: quest.copyWith(
          question: quest.instruction,
          correctAnswer: StoryBuilderController.buildStitchedParagraph(
            quest.correctOrder!,
            quest.sentences!,
          ),
        ),
        userAnswer: StoryBuilderController.buildStitchedParagraph(
          current,
          quest.sentences!,
        ),
      );
    }
  }

  void _onTimeUp(EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value || isFirstStagePassedNotifier.value) return;
    _hadMistakeOnQuest = true;
    _comboStreak.value = 0;
    _shakeCount.value++;
    final expected = (quest.sentences != null && quest.correctOrder != null)
        ? StoryBuilderController.buildStitchedParagraph(
            quest.correctOrder!,
            quest.sentences!,
          )
        : '';
    submitWrongAnswer(
      quest: quest.copyWith(
        question: quest.instruction,
        correctAnswer: expected,
      ),
      userAnswer: '[Time expired]',
    );
  }

  void _submitVoiceFinale(bool confirmed, EliteMasteryQuest quest) {
    if (isAnsweredNotifier.value) return;
    if (confirmed) {
      submitCorrectAnswer();
    } else {
      final expected = (quest.sentences != null && quest.correctOrder != null)
          ? StoryBuilderController.buildStitchedParagraph(
              quest.correctOrder!,
              quest.sentences!,
            )
          : 'Read the story aloud';
      submitWrongAnswer(
        quest: quest.copyWith(
          question: 'Speak the story',
          correctAnswer: expected,
        ),
        userAnswer: '[Skipped speaking]',
      );
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 140), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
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
      listenWhen: eliteMasteryListenWhen,
      listener: onEliteMasteryStateChanged,
      builder: (context, state) {
        if (state is EliteMasteryLoaded &&
            state.isHintVisible &&
            !_hintAppliedForQuest) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _applyHintAutoLock(state.currentQuest);
          });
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
              isFinalFailure: state is EliteMasteryLoaded
                  ? (state.isFinalFailure || state.livesRemaining <= 0)
                  : false,
              showConfetti: showConfettiNotifier.value,
              useScrolling: false,
              disablePadding: true,
              fullScreenContent: true,
              onPause: () {
                soundService.stopTts();
                soundService.stopAudio();
                onGamePaused();
              },
              onResume: onGameResumed,
              onContinue: () => context.read<EliteMasteryBloc>().add(
                const NextEliteQuestion(),
              ),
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
    if (state is EliteMasteryLoaded) {
      if (state.quests.isEmpty) return const SizedBox.shrink();
      return _buildBodyWatcher(state, theme);
    }
    if (state is EliteMasteryGameOver && state.quests.isNotEmpty) {
      return Opacity(
        opacity: 0.5,
        child: AbsorbPointer(
          child: _buildBodyWatcher(
            EliteMasteryLoaded(
              quests: state.quests,
              currentIndex: state.currentIndex,
              livesRemaining: 0,
            ),
            theme,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildBodyWatcher(EliteMasteryLoaded state, ThemeResult theme) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _stitchedIndices,
        _brokenSeamIndex,
        _comboStreak,
        _shakeCount,
        _hintLockedSlot0,
        isFirstStagePassedNotifier,
        isAnsweredNotifier,
      ]),
      builder: (context, _) => StoryMasteryBody(
        level: widget.level,
        state: state,
        theme: theme,
        scrollController: _scrollController,
        timerKey: timerKey,
        stitchedIndices: _stitchedIndices.value,
        brokenSeamIndex: _brokenSeamIndex.value,
        comboStreak: _comboStreak.value,
        shakeCount: _shakeCount.value,
        hintLockedSlot0: _hintLockedSlot0.value,
        isFirstStagePassed: isFirstStagePassedNotifier.value,
        isAnswered: isAnsweredNotifier.value,
        onCardTap: _onCardTap,
        onPopFromPosition: _onPopFromPosition,
        onSubmitStitch: () => _submitStitch(state.currentQuest),
        onTimeUp: () => _onTimeUp(state.currentQuest),
        onVoiceFinale: (ok) => _submitVoiceFinale(ok, state.currentQuest),
      ),
    );
  }
}

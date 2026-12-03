import 'dart:math';
import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_practice_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_blind_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_scene_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_practice_tumbler_card.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Guided Practice Phase screen for Idioms: "Idiom Reel Lock & Native Usage Filter".
class IdiomsPracticeScreen extends StatefulWidget {
  final int level;
  final IdiomsRepository? repository;
  final IdiomAssetLoader? assetLoader;
  final Random? random;

  const IdiomsPracticeScreen({
    super.key,
    required this.level,
    this.repository,
    this.assetLoader,
    this.random,
  });

  @override
  State<IdiomsPracticeScreen> createState() => _IdiomsPracticeScreenState();
}

class _IdiomsPracticeScreenState extends State<IdiomsPracticeScreen> {
  late final IdiomsPracticeController _controller;
  final ScrollController _scrollController = ScrollController();
  int _lastDrillIndex = 0;
  bool _lastIsRetryRound = false;

  @override
  void initState() {
    super.initState();
    _controller = IdiomsPracticeController(
      level: widget.level,
      repository: widget.repository,
      assetLoader: widget.assetLoader,
      random: widget.random,
    );
    _controller.currentIndex.addListener(_handleDrillChanged);
    _controller.isRetryRound.addListener(_handleDrillChanged);
    _controller.preWarmTts();
    _controller.load();
  }

  void _handleDrillChanged() {
    final idx = _controller.currentIndex.value;
    final retry = _controller.isRetryRound.value;
    if (idx != _lastDrillIndex || retry != _lastIsRetryRound) {
      _lastDrillIndex = idx;
      _lastIsRetryRound = retry;
      if (mounted) {
        VocabularyScrollbar.resetOffset(context, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    _controller.currentIndex.removeListener(_handleDrillChanged);
    _controller.isRetryRound.removeListener(_handleDrillChanged);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _finishPracticePhase() {
    _controller.stopTts();
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'idioms',
      level: widget.level,
      phase: 'practice',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.drills,
        _controller.currentIndex,
        _controller.reelPositions,
        _controller.selectedSceneIndex,
        _controller.hasChecked,
        _controller.isCorrect,
        _controller.feedbackText,
        _controller.showHint,
        _controller.missCount,
        _controller.shakeCount,
        _controller.typedAnswer,
        _controller.showMaskClue,
        _controller.isRetryRound,
        _controller.retryCount,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final err = _controller.errorMessage.value;
        final drill = _controller.currentDrill;

        return PracticePhaseScaffold(
          title: context.tr(
            'idioms_game.practice_title',
            fallback: 'Idiom practice',
          ),
          gameType: 'idioms',
          level: widget.level,
          currentExerciseIndex: _controller.currentIndex.value,
          totalExercises: _controller.drills.value.isEmpty
              ? 1
              : _controller.drills.value.length,
          isLoading: isLoading,
          isHintAvailable: _controller.isHintAvailable,
          onHint: _controller.isHintAvailable ? _controller.toggleHint : null,
          actionLabel: context.tr(
            _controller.actionLabelKey,
            fallback: _controller.actionLabel,
          ),
          isActionEnabled: _controller.isActionEnabled,
          onComplete: () =>
              _controller.handlePrimaryAction(onComplete: _finishPracticePhase),
          child: isLoading
              ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
              : (err != null || drill == null)
              ? GameErrorView(
                  message:
                      err ??
                      context.tr(
                        'idioms_game.practice_error',
                        fallback: 'Unable to load practice drills.',
                      ),
                  primaryColor: theme.primaryColor,
                  onRetry: _controller.load,
                )
              : drill.source.isPhraseTumbler
              ? IdiomsPracticeTumblerCard(
                  drill: drill,
                  index: _controller.currentIndex.value,
                  totalCount: _controller.drills.value.length,
                  reelPositions: _controller.reelPositions.value,
                  hasChecked: _controller.hasChecked.value,
                  isCorrect: _controller.isCorrect.value,
                  feedbackText: _controller.feedbackText.value,
                  showHint: _controller.showHint.value,
                  missCount: _controller.missCount.value,
                  shakeCount: _controller.shakeCount.value,
                  primaryColor: theme.primaryColor,
                  isRetryRound: _controller.isRetryRound.value,
                  retryCount: _controller.retryCount.value,
                  scrollController: _scrollController,
                  onCycleReel: _controller.cycleReel,
                  onSpeak: _controller.speak,
                  onRevealAnswer: _controller.revealAnswer,
                )
              : drill.source.isBlindRecall
              ? IdiomsPracticeBlindCard(
                  drill: drill,
                  index: _controller.currentIndex.value,
                  totalCount: _controller.drills.value.length,
                  isRetryRound: _controller.isRetryRound.value,
                  retryCount: _controller.retryCount.value,
                  typedAnswer: _controller.typedAnswer.value,
                  showMaskClue: _controller.showMaskClue.value,
                  hasChecked: _controller.hasChecked.value,
                  isCorrect: _controller.isCorrect.value,
                  feedbackText: _controller.feedbackText.value,
                  showHint: _controller.showHint.value,
                  missCount: _controller.missCount.value,
                  shakeCount: _controller.shakeCount.value,
                  primaryColor: theme.primaryColor,
                  scrollController: _scrollController,
                  onTypedChanged: _controller.setTypedAnswer,
                  onToggleMaskClue: _controller.toggleMaskClue,
                  onSubmitInput: () => _controller.handlePrimaryAction(
                    onComplete: _finishPracticePhase,
                  ),
                  onSpeak: _controller.speak,
                  onRevealAnswer: _controller.revealAnswer,
                )
              : IdiomsPracticeSceneCard(
                  drill: drill,
                  index: _controller.currentIndex.value,
                  totalCount: _controller.drills.value.length,
                  selectedIndex: _controller.selectedSceneIndex.value,
                  hasChecked: _controller.hasChecked.value,
                  isCorrect: _controller.isCorrect.value,
                  feedbackText: _controller.feedbackText.value,
                  showHint: _controller.showHint.value,
                  missCount: _controller.missCount.value,
                  shakeCount: _controller.shakeCount.value,
                  primaryColor: theme.primaryColor,
                  isRetryRound: _controller.isRetryRound.value,
                  retryCount: _controller.retryCount.value,
                  scrollController: _scrollController,
                  onSelectScene: _controller.selectScene,
                  onSpeak: _controller.speak,
                  onRevealAnswer: _controller.revealAnswer,
                ),
        );
      },
    );
  }
}

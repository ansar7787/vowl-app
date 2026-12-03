import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_learn_controller.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_learn_stepper_card.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';

/// Interactive Learn Phase screen for Idioms: "Metaphor Story Stepper".
class IdiomsLearnScreen extends StatefulWidget {
  final int level;
  final IdiomsRepository? repository;
  final IdiomAssetLoader? assetLoader;

  const IdiomsLearnScreen({
    super.key,
    required this.level,
    this.repository,
    this.assetLoader,
  });

  @override
  State<IdiomsLearnScreen> createState() => _IdiomsLearnScreenState();
}

class _IdiomsLearnScreenState extends State<IdiomsLearnScreen> {
  late final IdiomsLearnController _controller;
  final ScrollController _scrollController = ScrollController();
  int _lastItemIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = IdiomsLearnController(
      level: widget.level,
      repository: widget.repository,
      assetLoader: widget.assetLoader,
    );
    _controller.currentIndex.addListener(_handleCardChanged);
    _controller.preWarmTts();
    _controller.load();
  }

  void _handleCardChanged() {
    if (_controller.currentIndex.value != _lastItemIndex) {
      _lastItemIndex = _controller.currentIndex.value;
      if (mounted) {
        VocabularyScrollbar.resetOffset(context, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    _controller.currentIndex.removeListener(_handleCardChanged);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _finishLearnPhase() {
    _controller.stopTts();
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'idioms',
      level: widget.level,
      phase: 'learn',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('vocabulary', level: widget.level);

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.currentBeat,
        _controller.selectedReaction,
        _controller.reactionCorrect,
        _controller.shakeCount,
        _controller.isSpeaking,
        _controller.nudgeReaction,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final err = _controller.errorMessage.value;
        final item = _controller.currentItem;

        return LearnPhaseScaffold(
          title: context.tr('idioms_game.learn_title', fallback: 'Idioms'),
          gameType: 'idioms',
          level: widget.level,
          isLoading: isLoading,
          actionLabel: context.tr(
            _controller.actionLabelKey,
            fallback: _controller.actionLabel,
          ),
          isActionEnabled: _controller.isActionEnabled,
          onPrevious: _controller.canGoPrevious
              ? _controller.handlePrevious
              : null,
          onDisabledActionTap: _controller.triggerReactionNudge,
          onComplete: () =>
              _controller.handlePrimaryAction(onComplete: _finishLearnPhase),
          child: isLoading
              ? VocabularyPhaseShimmer(primaryColor: theme.primaryColor)
              : (err != null || item == null)
              ? GameErrorView(
                  message:
                      err ??
                      context.tr(
                        'idioms_game.learn_error',
                        fallback: 'Unable to load idioms.',
                      ),
                  primaryColor: theme.primaryColor,
                  onRetry: _controller.load,
                )
              : IdiomsLearnStepperCard(
                  item: item,
                  currentIndex: _controller.currentIndex.value,
                  totalCount: _controller.items.value.length,
                  currentBeat: _controller.currentBeat.value,
                  selectedReaction: _controller.selectedReaction.value,
                  reactionCorrect: _controller.reactionCorrect.value,
                  shakeCount: _controller.shakeCount.value,
                  isSpeaking: _controller.isSpeaking.value,
                  nudgeReaction: _controller.nudgeReaction.value,
                  primaryColor: theme.primaryColor,
                  scrollController: _scrollController,
                  onBeatTap: _controller.jumpToBeat,
                  onSpeak: _controller.speak,
                  onSelectReaction: _controller.selectReaction,
                ),
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_phase_data_source.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_tts_helper.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clash_fixer_card.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_board.dart';

/// Guided Practice screen for Context Clues:
/// Visual Clue Wire + Context Clash Fixer with unified scaffold CTA.
class ContextCluesPracticeScreen extends StatefulWidget {
  final int level;
  final AssetBundle? assetBundle;
  final ContextCluesPhaseDataSource? dataSource;

  const ContextCluesPracticeScreen({
    super.key,
    required this.level,
    this.assetBundle,
    this.dataSource,
  });

  @override
  State<ContextCluesPracticeScreen> createState() =>
      _ContextCluesPracticeScreenState();
}

class _ContextCluesPracticeScreenState
    extends State<ContextCluesPracticeScreen> {
  late final ContextCluesPracticeController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _didStartLoad = false;

  @override
  void initState() {
    super.initState();
    _controller = ContextCluesPracticeController(dataSource: widget.dataSource);
    unawaited(ContextCluesTtsHelper.preWarmConfiguredLanguages());
  }

  void _reloadLevel() {
    _controller.loadLevel(
      widget.level,
      bundle: widget.assetBundle ?? DefaultAssetBundle.of(context),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartLoad) {
      _didStartLoad = true;
      _reloadLevel();
    }
  }

  @override
  void dispose() {
    ContextCluesTtsHelper.stopAll();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _onPrimaryAction() {
    _hapticSelection();
    ContextCluesTtsHelper.stopAll();
    final moved = _controller.advance();
    if (moved) {
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'contextClues',
        level: widget.level,
        phase: 'practice',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.hintVisible,
        _controller.feedbackMessage,
        _controller.isExerciseSolved,
        _controller.shakeTick,
        _controller.rightMeanings,
        _controller.activeLeftPin,
        _controller.connectedWires,
        _controller.clashClueSpotted,
        _controller.chosenRepairWord,
      ]),
      builder: (context, _) {
        final loading = _controller.isLoading.value;
        final errorMsg = _controller.errorMessage.value;
        final items = _controller.items.value;
        final index = _controller.currentIndex.value;
        final item = _controller.currentItem;
        final solved = _controller.isExerciseSolved.value;
        final isLast = _controller.isLastExercise;

        return PracticePhaseScaffold(
          title: 'Context Clues Practice',
          gameType: 'contextClues',
          level: widget.level,
          currentExerciseIndex: index,
          totalExercises: items.isNotEmpty ? items.length : 1,
          isLoading: loading,
          isHintAvailable:
              !loading &&
              errorMsg == null &&
              item != null &&
              !_controller.hintVisible.value &&
              !solved,
          onHint: () {
            _hapticSelection();
            _controller.toggleHint();
          },
          isActionEnabled: !loading && errorMsg == null && solved,
          actionLabel: isLast ? 'Start Quiz' : 'Next Exercise',
          onComplete: _onPrimaryAction,
          child: loading
              ? const VocabularyPhaseShimmer(primaryColor: CategoryColors.vocabulary)
              : errorMsg != null || item == null
              ? GameErrorView(
                  message:
                      errorMsg ??
                      'Could not load Context Clues Practice exercises.',
                  primaryColor: CategoryColors.vocabulary,
                  onRetry: _reloadLevel,
                  onExit: () => Navigator.of(context).maybePop(),
                )
              : VocabularyScrollbar(
                  controller: _scrollController,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                  child: item.isClueWire
                      ? PracticeClueWireBoard(
                          item: item,
                          rightMeanings: _controller.rightMeanings.value,
                          activeLeftPin: _controller.activeLeftPin.value,
                          connectedWires: _controller.connectedWires.value,
                          hintVisible: _controller.hintVisible.value,
                          feedbackMessage: _controller.feedbackMessage.value,
                          isSolved: solved,
                          shakeTick: _controller.shakeTick.value,
                          onSelectLeftPin: (idx) {
                            _hapticSelection();
                            _controller.selectLeftPin(idx);
                          },
                          onSelectRightPin: (idx) {
                            _hapticSelection();
                            _controller.selectRightPin(idx);
                          },
                        )
                      : PracticeClashFixerCard(
                          item: item,
                          clueSpotted: _controller.clashClueSpotted.value,
                          chosenRepairWord: _controller.chosenRepairWord.value,
                          isSolved: solved,
                          hintVisible: _controller.hintVisible.value,
                          feedbackMessage: _controller.feedbackMessage.value,
                          shakeTick: _controller.shakeTick.value,
                          onSpotClashingClue: () {
                            _hapticSelection();
                            _controller.spotClashingClue();
                          },
                          onTapWrongPassageToken: () {
                            _hapticSelection();
                            _controller.tapNonCluePassageWord();
                          },
                          onSelectRepairWord: (word) {
                            _hapticSelection();
                            _controller.selectRepairWord(word);
                          },
                        ),
                ),
                ),
        );
      },
    );
  }
}

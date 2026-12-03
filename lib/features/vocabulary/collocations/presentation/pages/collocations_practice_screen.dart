import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_practice_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_message_polish_card.dart';

/// Practice phase screen for Collocations: "Native Message Polish".
class CollocationsPracticeScreen extends StatefulWidget {
  final int level;
  final CollocationsPracticeLoader? loader;
  final AssetBundle? bundle;
  final VoidCallback? onPhaseComplete;

  const CollocationsPracticeScreen({
    super.key,
    required this.level,
    this.loader,
    this.bundle,
    this.onPhaseComplete,
  });

  @override
  State<CollocationsPracticeScreen> createState() =>
      _CollocationsPracticeScreenState();
}

class _CollocationsPracticeScreenState
    extends State<CollocationsPracticeScreen> {
  late final CollocationsPracticeController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = CollocationsPracticeController(
      loader: widget.loader,
      bundle: widget.bundle,
    );
    _controller.load(widget.level);
    unawaited(CollocationsTtsHelper.preWarmConfiguredLanguages());
  }

  @override
  void dispose() {
    CollocationsTtsHelper.stopAll();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _navigateToMastery() {
    CollocationsTtsHelper.stopAll();
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'collocations',
      level: widget.level,
      phase: 'practice',
      onOverrideComplete: widget.onPhaseComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.amber.shade700;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.hintVisible,
        _controller.isDrillComplete,
      ]),
      builder: (context, _) {
        final loading = _controller.isLoading.value;
        final error = _controller.errorMessage.value;
        final list = _controller.items.value;
        final idx = _controller.currentIndex.value;
        final item = _controller.currentItem;
        final complete = _controller.isDrillComplete.value;
        final hintVisible = _controller.hintVisible.value;

        final actionLabel = list.isEmpty
            ? context.tr('collocations_ui.continue', fallback: 'Continue')
            : (idx < list.length - 1
                  ? context.tr(
                      'collocations_ui.next_message',
                      args: ['${idx + 1}', '${list.length}'],
                      fallback: 'Next (${idx + 1}/${list.length})',
                    )
                  : context.tr(
                      'collocations_ui.enter_mastery',
                      fallback: 'Start Challenge',
                    ));

        return PracticePhaseScaffold(
          title: context.tr(
            'collocations_ui.message_polish',
            fallback: 'Fix the Message',
          ),
          gameType: 'collocations',
          level: widget.level,
          currentExerciseIndex: idx,
          totalExercises: list.isEmpty ? 1 : list.length,
          isLoading: loading,
          actionLabel: actionLabel,
          isActionEnabled: !loading && error == null && complete,
          isHintAvailable:
              !loading && error == null && !hintVisible && !complete,
          onHint: _controller.revealHint,
          onComplete: () {
            final prevIndex = _controller.currentIndex.value;
            _controller.nextOrComplete(_navigateToMastery);
            if (_controller.currentIndex.value != prevIndex) {
              VocabularyScrollbar.resetOffset(context, _scrollController);
            }
          },
          child: loading
              ? VocabularyPhaseShimmer(primaryColor: primaryColor)
              : error != null || item == null
              ? GameErrorView(
                  message:
                      error ??
                      'Could not load this practice session. Please try again.',
                  primaryColor: primaryColor,
                  onRetry: () => _controller.load(widget.level),
                )
              : VocabularyScrollbar(
                  controller: _scrollController,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 14.h,
                    ),
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      _controller.activeRepairIndex,
                      _controller.spottedSlots,
                      _controller.repairedSlots,
                      _controller.trapFeedback,
                      _controller.wrongChoiceTried,
                      _controller.ruleTipBanner,
                      _controller.shakeCount,
                      _controller.recallDraft,
                      _controller.recallLetterBank,
                      _controller.recallFallbackToChoices,
                    ]),
                    builder: (context, _) {
                      return CollocationMessagePolishCard(
                        item: item,
                        activeRepairIndex: _controller.activeRepairIndex.value,
                        spottedSlots: _controller.spottedSlots.value,
                        repairedSlots: _controller.repairedSlots.value,
                        trapFeedback: _controller.trapFeedback.value,
                        wrongChoiceTried: _controller.wrongChoiceTried.value,
                        ruleTipBanner: _controller.ruleTipBanner.value,
                        hintVisible: hintVisible,
                        shakeCount: _controller.shakeCount.value,
                        isDrillComplete: complete,
                        recallDraft: _controller.recallDraft.value,
                        recallLetterBank: _controller.recallLetterBank.value,
                        recallFallbackToChoices:
                            _controller.recallFallbackToChoices.value,
                        onSelectSlot: _controller.selectRepairSlot,
                        onChooseAnchor: _controller.chooseAnchor,
                        onSpeakFullMessage: _controller.speakFullMessage,
                        onTapNaturalSegment: _controller.tapNaturalSegment,
                        onTapRecallLetter: _controller.tapRecallLetter,
                        onBackspaceRecall: _controller.backspaceRecallLetter,
                        onUseChoiceFallback: _controller.switchToChoices,
                      );
                    },
                  ),
                ),
                ),
        );
      },
    );
  }
}

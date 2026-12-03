import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_learn_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_glue_lab_card.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_sibling_strip.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_tricky_pairs_banner.dart';

/// Learn phase screen for Collocations: "Two-Word Glue Lab".
class CollocationsLearnScreen extends StatefulWidget {
  final int level;
  final CollocationsLearnLoader? loader;
  final AssetBundle? bundle;
  final VoidCallback? onPhaseComplete;

  const CollocationsLearnScreen({
    super.key,
    required this.level,
    this.loader,
    this.bundle,
    this.onPhaseComplete,
  });

  @override
  State<CollocationsLearnScreen> createState() =>
      _CollocationsLearnScreenState();
}

class _CollocationsLearnScreenState extends State<CollocationsLearnScreen> {
  late final CollocationsLearnController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = CollocationsLearnController(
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

  void _navigateToPractice() {
    CollocationsTtsHelper.stopAll();
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'collocations',
      level: widget.level,
      phase: 'learn',
      onOverrideComplete: widget.onPhaseComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = AppColors.indigo500;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.isUnlocked,
      ]),
      builder: (context, _) {
        final loading = _controller.isLoading.value;
        final error = _controller.errorMessage.value;
        final list = _controller.items.value;
        final idx = _controller.currentIndex.value;
        final item = _controller.currentItem;
        final unlocked = _controller.isUnlocked.value;

        final actionLabel = list.isEmpty
            ? context.tr('collocations_ui.continue', fallback: 'Continue')
            : (idx < list.length - 1
                  ? context.tr(
                      'collocations_ui.next_pair',
                      args: ['${idx + 1}', '${list.length}'],
                      fallback: 'Next (${idx + 1}/${list.length})',
                    )
                  : context.tr(
                      'collocations_ui.start_practice',
                      fallback: 'Start Practice',
                    ));

        return LearnPhaseScaffold(
          title: item != null
              ? context.tr(
                  'collocations_ui.glue_lab_title',
                  args: [item.pair],
                  fallback: 'Word Pairs: ${item.pair}',
                )
              : context.tr(
                  'collocations_ui.collocation_lab',
                  fallback: 'Word Pairs',
                ),
          gameType: 'collocations',
          level: widget.level,
          isLoading: loading,
          actionLabel: actionLabel,
          isActionEnabled: !loading && error == null && unlocked,
          onPrevious: idx > 0
              ? () {
                  _controller.previous();
                  VocabularyScrollbar.resetOffset(context, _scrollController);
                }
              : null,
          onDisabledActionTap: _controller.triggerLockedNudge,
          onComplete: () {
            final prevIndex = _controller.currentIndex.value;
            _controller.nextOrComplete(_navigateToPractice);
            if (_controller.currentIndex.value != prevIndex) {
              VocabularyScrollbar.resetOffset(context, _scrollController);
            }
          },
          child: loading
              ? const VocabularyPhaseShimmer(primaryColor: primaryColor)
              : error != null || item == null
              ? GameErrorView(
                  message:
                      error ??
                      'Could not load this collocation lesson. Please try again.',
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
                      _controller.testedWord,
                      _controller.naturalnessScore,
                      _controller.feedbackMessage,
                      _controller.lastTestNatural,
                      _controller.alternativePairs,
                      _controller.testedWords,
                      _controller.shakeCount,
                      _controller.showLockedNudge,
                      _controller.activeAudioLabel,
                      _controller.trickyPairs,
                      _controller.trickyEntries,
                      _controller.weakPatternFamily,
                    ]),
                    builder: (context, _) {
                      final trickyPairs = _controller.trickyPairs.value;
                      final trickyEntries = _controller.trickyEntries.value;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _LearnStepStrip(
                            currentIndex: idx,
                            total: list.length,
                            primaryColor: primaryColor,
                          ),
                          SizedBox(height: 12.h),
                          CollocationGlueLabCard(
                            item: item,
                            testedWord: _controller.testedWord.value,
                            naturalnessScore:
                                _controller.naturalnessScore.value,
                            feedbackMessage: _controller.feedbackMessage.value,
                            lastTestNatural: _controller.lastTestNatural.value,
                            alternativePairs:
                                _controller.alternativePairs.value,
                            isUnlocked: unlocked,
                            testedWords: _controller.testedWords.value,
                            shakeCount: _controller.shakeCount.value,
                            showLockedNudge: _controller.showLockedNudge.value,
                            primaryColor: primaryColor,
                            onTestCandidate: _controller.testCandidate,
                            onSpeakAlternative: _controller.speakText,
                          ),
                          if (unlocked) ...[
                            SizedBox(height: 12.h),
                            CollocationSiblingStrip(
                              coreRule: item.coreRule,
                              siblings: item.siblingPairs,
                              activeAudioLabel:
                                  _controller.activeAudioLabel.value,
                              primaryColor: primaryColor,
                              onSpeakSibling: _controller.speakText,
                            ),
                          ],
                          if (trickyPairs.isNotEmpty) ...[
                            SizedBox(height: 12.h),
                            CollocationTrickyPairsBanner(
                              pairs: trickyPairs,
                              entries: trickyEntries,
                              weakPatternFamily:
                                  _controller.weakPatternFamily.value,
                              activeAudioLabel:
                                  _controller.activeAudioLabel.value,
                              onSpeakPair: _controller.speakText,
                              onDismissPair: _controller.dismissTrickyPair,
                            ),
                          ],
                          SizedBox(height: 16.h),
                        ],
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

class _LearnStepStrip extends StatelessWidget {
  final int currentIndex;
  final int total;
  final Color primaryColor;

  const _LearnStepStrip({
    required this.currentIndex,
    required this.total,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: List.generate(total, (i) {
        final active = i <= currentIndex;
        return Expanded(
          child: Container(
            height: 5.h,
            margin: EdgeInsets.only(right: i < total - 1 ? 6.w : 0),
            decoration: BoxDecoration(
              color: active
                  ? primaryColor
                  : (isDark ? AppColors.slate800 : AppColors.slate200),
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
        );
      }),
    );
  }
}

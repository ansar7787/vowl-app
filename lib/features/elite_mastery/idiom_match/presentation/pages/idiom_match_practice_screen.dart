import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_practice_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_connections_board.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_weak_review_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_word_repair_card.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Practice Phase screen for Idiom Match ("Connections Clear + Word Repair").
class IdiomMatchPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const IdiomMatchPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<IdiomMatchPracticeScreen> createState() =>
      _IdiomMatchPracticeScreenState();
}

class _IdiomMatchPracticeScreenState extends State<IdiomMatchPracticeScreen> {
  late final IdiomPracticeController _controller;
  final ScrollController _scrollController = ScrollController();
  Timer? _repairScrollTimer;
  int _lastBoardIdx = 0;
  bool _wasRepairVisible = false;

  @override
  void initState() {
    super.initState();
    _controller = IdiomPracticeController(
      level: widget.level,
      assetLoader: widget.assetLoader,
    );
    _controller.currentIndex.addListener(_onBoardChanged);
    _controller.matchedPairIndices.addListener(_onPairsChanged);
    _controller.preWarmTts();
    _controller.load();
  }

  void _onBoardChanged() {
    if (_controller.currentIndex.value != _lastBoardIdx) {
      _lastBoardIdx = _controller.currentIndex.value;
      _wasRepairVisible = false;
      _repairScrollTimer?.cancel();
      if (mounted) {
        ElitePhaseHelper.resetScroll(context, _scrollController);
      }
    }
  }

  void _onPairsChanged() {
    final nowVisible = _controller.allPairsMatched;
    if (nowVisible && !_wasRepairVisible) {
      _wasRepairVisible = true;
      _repairScrollTimer?.cancel();
      _repairScrollTimer = Timer(const Duration(milliseconds: 160), () {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
        );
      });
    } else if (!nowVisible) {
      _wasRepairVisible = false;
    }
  }

  @override
  void dispose() {
    _repairScrollTimer?.cancel();
    _controller.currentIndex.removeListener(_onBoardChanged);
    _controller.matchedPairIndices.removeListener(_onPairsChanged);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _completePracticePhase() {
    ElitePhaseHelper.completePhase(
      context,
      gameType: 'idiomMatch',
      level: widget.level,
      phase: 'practice',
      onOverrideComplete: widget.onOverrideComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.boards,
        _controller.currentIndex,
        _controller.situationOrder,
        _controller.idiomChoices,
        _controller.selectedSituationIdx,
        _controller.selectedChoiceIdx,
        _controller.matchedPairIndices,
        _controller.boardFeedback,
        _controller.lastFeedbackWasMatch,
        _controller.boardShakeCount,
        _controller.boardMistakes,
        _controller.trippedPairIndices,
        _controller.showHint,
        _controller.isRepairSolved,
        _controller.repairFeedback,
        _controller.repairShakeCount,
        _controller.weakWarmupItem,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final err = _controller.errorMessage.value;
        final board = _controller.currentBoard;

        return PracticePhaseScaffold(
          title: 'Idiom Match Practice',
          gameType: 'idiomMatch',
          level: widget.level,
          isLoading: isLoading,
          currentExerciseIndex: _controller.currentIndex.value,
          totalExercises: _controller.boards.value.length,
          isHintAvailable: _controller.isHintAvailable,
          onHint: _controller.isHintAvailable ? _controller.toggleHint : null,
          actionLabel: _controller.actionLabel,
          isActionEnabled: _controller.isActionEnabled,
          onComplete: () =>
              _controller.advanceBoard(onComplete: _completePracticePhase),
          child: isLoading
              ? const GameShimmerLoading(
                  primaryColor: CategoryColors.eliteMastery,
                  includeHeader: false,
                  includeFooter: false,
                )
              : (err != null || board == null)
              ? GameErrorView(
                  message: err ?? 'Unable to load practice boards.',
                  primaryColor: CategoryColors.eliteMastery,
                  onRetry: _controller.load,
                )
              : PhaseScrollbar(
                  controller: _scrollController,
                  category: 'elite_mastery',
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_controller.weakWarmupItem.value != null &&
                                _controller.currentIndex.value == 0)
                              IdiomWeakReviewCard(
                                entry: _controller.weakWarmupItem.value!,
                                onSpeak: () => _controller.speakText(
                                  _controller.weakWarmupItem.value!.sentence,
                                ),
                                onDismiss: _controller.dismissWeakWarmup,
                              ),
                            if (_controller.showHint.value &&
                                board.hint.trim().isNotEmpty)
                              Container(
                                key: const Key('practice_hint_banner'),
                                margin: EdgeInsets.only(bottom: 12.h),
                                padding: EdgeInsets.all(14.r),
                                decoration: IdiomSurfaceStyle.flatCard(
                                  context,
                                  borderColor: IdiomSurfaceStyle.categoryAccent(
                                    context,
                                  ).withValues(alpha: 0.45),
                                  radius: 14,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.lightbulb_rounded,
                                          size: 17.sp,
                                          color:
                                              IdiomSurfaceStyle.categoryTextInk(
                                                context,
                                              ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          child: Text(
                                            board.hint,
                                            softWrap: true,
                                            style: IdiomSurfaceStyle.bodyStyle(
                                              ElitePhaseHelper.primaryInk(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    IdiomSurfaceStyle.translateBar(
                                      context,
                                      buttonKey: const Key(
                                        'practice_hint_translate_button',
                                      ),
                                      toggleKey: const Key(
                                        'practice_hint_translate_toggle',
                                      ),
                                      text: board.hint,
                                      label: context.tr(
                                        'games.idiom_match_translate_hint',
                                        fallback: 'Translate hint',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            IdiomConnectionsBoard(
                              board: board,
                              situationOrder: _controller.situationOrder.value,
                              idiomChoices: _controller.idiomChoices.value,
                              selectedSituationIdx:
                                  _controller.selectedSituationIdx.value,
                              selectedChoiceIdx:
                                  _controller.selectedChoiceIdx.value,
                              matchedPairIndices:
                                  _controller.matchedPairIndices.value,
                              feedbackText: _controller.boardFeedback.value,
                              lastFeedbackWasMatch:
                                  _controller.lastFeedbackWasMatch.value,
                              shakeCount: _controller.boardShakeCount.value,
                              boardMistakes: _controller.boardMistakes.value,
                              trippedPairIndices:
                                  _controller.trippedPairIndices.value,
                              showHint: _controller.showHint.value,
                              onSelectSituation: _controller.selectSituation,
                              onSelectChoice: _controller.selectIdiomChoice,
                              onReviewMatchedPair:
                                  _controller.reviewMatchedPair,
                            ),
                            if (_controller.allPairsMatched) ...[
                              SizedBox(height: 14.h),
                              IdiomWordRepairCard(
                                board: board,
                                isSolved: _controller.isRepairSolved.value,
                                feedbackText: _controller.repairFeedback.value,
                                shakeCount: _controller.repairShakeCount.value,
                                onTapWord: _controller.tapRepairWord,
                                onSpeakRepaired: () => _controller.speakText(
                                  board.repairedSentence,
                                ),
                              ),
                            ],
                            SizedBox(height: 16.h),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_learn_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_misuse_buster_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_quote_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_token_panel.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Interactive Learn Phase screen for Idiom Match ("Idiom X-Ray & Misuse Buster").
class IdiomMatchLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const IdiomMatchLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<IdiomMatchLearnScreen> createState() => _IdiomMatchLearnScreenState();
}

class _IdiomMatchLearnScreenState extends State<IdiomMatchLearnScreen> {
  late final IdiomLearnController _controller;
  final ScrollController _scrollController = ScrollController();
  int _lastCardIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = IdiomLearnController(
      level: widget.level,
      assetLoader: widget.assetLoader,
    );
    _controller.currentIndex.addListener(_onCardChanged);
    _controller.preWarmTts();
    _controller.load();
  }

  void _onCardChanged() {
    if (_controller.currentIndex.value != _lastCardIndex) {
      _lastCardIndex = _controller.currentIndex.value;
      if (mounted) {
        ElitePhaseHelper.resetScroll(context, _scrollController);
      }
    }
  }

  @override
  void dispose() {
    _controller.currentIndex.removeListener(_onCardChanged);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _completeLearnPhase() {
    ElitePhaseHelper.completePhase(
      context,
      gameType: 'idiomMatch',
      level: widget.level,
      phase: 'learn',
      onOverrideComplete: widget.onOverrideComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.revealedTokenIndices,
        _controller.activeTokenIndex,
        _controller.isSlowSpeed,
        _controller.isPlayingAudio,
        _controller.activeAudioSource,
        _controller.misuseBusted,
        _controller.meaningRevealed,
        _controller.busterFeedback,
        _controller.busterShakeCount,
        _controller.showActionNudge,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final err = _controller.errorMessage.value;
        final item = _controller.currentItem;

        return LearnPhaseScaffold(
          title: 'Idiom Match',
          gameType: 'idiomMatch',
          level: widget.level,
          isLoading: isLoading,
          actionLabel: _controller.actionLabel,
          isActionEnabled: _controller.isActionEnabled,
          onDisabledActionTap: _controller.triggerDisabledNudge,
          onPrevious: _controller.canGoPrevious
              ? _controller.previousItem
              : null,
          onComplete: () =>
              _controller.nextItem(onComplete: _completeLearnPhase),
          child: isLoading
              ? const GameShimmerLoading(
                  primaryColor: CategoryColors.eliteMastery,
                  includeHeader: false,
                  includeFooter: false,
                )
              : (err != null || item == null)
              ? GameErrorView(
                  message: err ?? 'Unable to load idioms for this level.',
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
                            IdiomXrayQuoteCard(
                              item: item,
                              currentIndex: _controller.currentIndex.value,
                              totalCount: _controller.items.value.length,
                              isSlowSpeed: _controller.isSlowSpeed.value,
                              activeAudioSource:
                                  _controller.activeAudioSource.value,
                              onToggleSpeed: _controller.toggleSpeed,
                              onSpeakQuote: () => _controller.speakText(
                                item.naturalQuote,
                                source: 'quote',
                              ),
                              onSpeakIdiom: () => _controller.speakText(
                                item.idiom,
                                source: 'idiom',
                              ),
                            ),
                            SizedBox(height: 12.h),
                            IdiomXrayTokenPanel(
                              item: item,
                              revealedIndices:
                                  _controller.revealedTokenIndices.value,
                              activeIndex: _controller.activeTokenIndex.value,
                              meaningRevealed:
                                  _controller.meaningRevealed.value,
                              isPlayingReply:
                                  _controller.activeAudioSource.value ==
                                  'reply',
                              onTapToken: _controller.tapWordToken,
                              onRevealMeaning: _controller.revealMeaning,
                              onSpeakReply: item.naturalReply.trim().isNotEmpty
                                  ? () => _controller.speakText(
                                      item.naturalReply,
                                      source: 'reply',
                                    )
                                  : null,
                            ),
                            SizedBox(height: 12.h),
                            IdiomMisuseBusterCard(
                              item: item,
                              isBusted: _controller.misuseBusted.value,
                              feedbackText: _controller.busterFeedback.value,
                              shakeCount: _controller.busterShakeCount.value,
                              showNudge: _controller.showActionNudge.value,
                              onTapVariant: _controller.tapVariantOption,
                            ),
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

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_progress_recorder.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/game_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_audio_controls.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/learn_context_scrubber_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/learn_scene_lens_card.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/weak_pairs_review_card.dart';

/// Learn Phase Screen for Contextual Usage ("Word Guide").
class ContextualUsageLearnScreen extends StatefulWidget {
  final int level;
  final List<ContextualUsageLearnItem>? initialItems;
  final Future<List<ContextualUsageLearnItem>> Function(int level)? loader;
  final Future<bool> Function(String assetPath)? assetAudioPlayer;

  const ContextualUsageLearnScreen({
    super.key,
    required this.level,
    this.initialItems,
    this.loader,
    this.assetAudioPlayer,
  });

  @override
  State<ContextualUsageLearnScreen> createState() =>
      _ContextualUsageLearnScreenState();
}

class _ContextualUsageLearnScreenState
    extends State<ContextualUsageLearnScreen> {
  late final ContextualUsagePhaseController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    preWarmContextTts(locale: 'en-US');
    _controller = ContextualUsagePhaseController(level: widget.level);
    _controller.loadLearn(
      initialItems: widget.initialItems,
      loader: widget.loader,
    );
  }

  @override
  void dispose() {
    _stopTts();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _stopTts() {
    TtsSpeakerButtonWidget.stopAll();
  }

  Future<void> _speakOrStop(String text, {String? audioAsset}) =>
      playOrToggleContextAudio(
        text: text,
        slow: _controller.slowSpeechMode.value,
        audioAsset: audioAsset,
        assetAudioPlayer: widget.assetAudioPlayer,
      );

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  void _onNextOrComplete() {
    _stopTts();
    if (_controller.currentIndex.value < _controller.learnItems.length - 1) {
      _hapticSelection();
      _controller.moveLearnItem(1);
      return;
    }

    PhaseProgressRecorder.recordPhaseCompleted(
      context,
      gameType: 'contextualUsage',
      level: widget.level,
      phase: 'learn',
    );
    context.pushReplacement(
      '/practice?category=vocabulary&gameType=contextualUsage&level=${widget.level}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final learnTitle = context.tr(
      'contextual_usage_ui.learn_title',
      fallback: 'Word Guide',
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, loading, _) {
        if (loading) {
          return LearnPhaseScaffold(
            title: learnTitle,
            gameType: 'contextualUsage',
            level: widget.level,
            isLoading: true,
            isActionEnabled: false,
            onComplete: () {},
            child: const GameShimmerLoading(
              primaryColor: AppColors.indigo500,
              includeHeader: false,
              includeFooter: false,
            ),
          );
        }

        return ValueListenableBuilder<String?>(
          valueListenable: _controller.errorMessage,
          builder: (context, error, _) {
            if (error != null || _controller.learnItems.isEmpty) {
              return LearnPhaseScaffold(
                title: learnTitle,
                gameType: 'contextualUsage',
                level: widget.level,
                isActionEnabled: false,
                onComplete: () {},
                child: GameErrorView(
                  message:
                      error ??
                      context.tr(
                        'contextual_usage_ui.no_learn_available',
                        fallback: 'No examples available.',
                      ),
                  primaryColor: AppColors.indigo500,
                  onRetry: () => _controller.loadLearn(
                    initialItems: widget.initialItems,
                    loader: widget.loader,
                  ),
                ),
              );
            }

            return ListenableBuilder(
              listenable: Listenable.merge([
                _controller.currentIndex,
                _controller.selectedStopIndex,
                _controller.visitedStops,
                _controller.slowSpeechMode,
                _controller.weakPairs,
              ]),
              builder: (context, _) {
                final items = _controller.learnItems;
                final idx = _controller.currentIndex.value;
                final item = items[idx];
                final stopIdx = _controller.selectedStopIndex.value.clamp(
                  0,
                  item.scenes.length - 1,
                );
                final scene = item.scenes[stopIdx];
                final allExplored = _controller.isLearnItemExplored(item);
                final isLast = idx >= items.length - 1;

                return LearnPhaseScaffold(
                  title: learnTitle,
                  gameType: 'contextualUsage',
                  level: widget.level,
                  isActionEnabled: allExplored,
                  actionLabel: isLast
                      ? context.tr(
                          'contextual_usage_ui.action_start_practice',
                          fallback: 'Start Practice',
                        )
                      : context.tr(
                          'contextual_usage_ui.action_next_pair',
                          args: ['${idx + 1}', '${items.length}'],
                          fallback: 'Next Pair (${idx + 1}/${items.length})',
                        ),
                  onPrevious: idx > 0
                      ? () {
                          _stopTts();
                          _hapticSelection();
                          _controller.moveLearnItem(-1);
                        }
                      : null,
                  onDisabledActionTap: () {
                    CustomSnackBar.show(
                      context: context,
                      message: context.tr(
                        'contextual_usage_ui.explore_stops_toast',
                        args: ['${item.scenes.length}'],
                        fallback:
                            'Check all ${item.scenes.length} examples above first.',
                      ),
                      type: CustomSnackBarType.info,
                    );
                  },
                  onComplete: _onNextOrComplete,
                  child: GameScrollbar(
                    controller: _scrollController,
                    thumbColor: CategoryColors.forCategory(
                      'vocabulary',
                    ).withValues(alpha: 0.55),
                    thickness: 3.5.w,
                    child: SingleChildScrollView(
                      key: const Key('contextual_usage_learn_scroll'),
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 14.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_controller.weakPairs.value.isNotEmpty)
                            WeakPairsReviewCard(
                              entries: _controller.weakPairs.value,
                              isDark: isDark,
                              onMarkReviewed: _controller.markWeakPairReviewed,
                              onSpeakExample: (text) => _speakOrStop(text),
                            ),
                          _PairHeaderCard(
                            item: item,
                            itemIndex: idx,
                            totalItems: items.length,
                            isDark: isDark,
                          ),
                          SizedBox(height: 12.h),
                          LearnContextScrubberBar(
                            scenes: item.scenes,
                            activeIndex: stopIdx,
                            visitedIndices: _controller.visitedStops.value,
                            isDark: isDark,
                            onStopSelected: (nextStop) {
                              _stopTts();
                              _hapticSelection();
                              _controller.selectStop(
                                nextStop,
                                item.scenes.length,
                              );
                            },
                          ),
                          SizedBox(height: 12.h),
                          LearnSceneLensCard(
                            scene: scene,
                            memoryHook: item.quickMemoryHook,
                            collocations: item.collocations,
                            stopIndex: stopIdx,
                            allExplored: allExplored,
                            isSlowSpeech: _controller.slowSpeechMode.value,
                            isDark: isDark,
                            onToggleSlowSpeech: () {
                              _hapticSelection();
                              _controller.toggleSlowSpeech();
                            },
                            onSpeak: () {
                              _hapticSelection();
                              _speakOrStop(
                                scene.audioSentence,
                                audioAsset: scene.audioAsset,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _PairHeaderCard extends StatelessWidget {
  final ContextualUsageLearnItem item;
  final int itemIndex;
  final int totalItems;
  final bool isDark;

  const _PairHeaderCard({
    required this.item,
    required this.itemIndex,
    required this.totalItems,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final pairText = item.wordPair.join('  vs.  ');
    return Container(
      width: double.infinity,
      padding: ContextualUsageTokens.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.indigo500.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(ContextualUsageTokens.cardRadius),
        border: Border.all(color: AppColors.indigo500.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.indigo500,
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.tagRadius,
                  ),
                ),
                child: Text(
                  '${item.cefr} · ${itemIndex + 1}/$totalItems',
                  style: ContextualUsageTokens.label(Colors.white),
                ),
              ),
              if (item.register != null && item.register!.trim().isNotEmpty)
                Container(
                  key: const Key('learn_register_pill'),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.slate800 : Colors.white)
                        .withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(
                      ContextualUsageTokens.tagRadius,
                    ),
                    border: Border.all(
                      color: AppColors.indigo500.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    item.register!,
                    style: ContextualUsageTokens.label(
                      isDark ? AppColors.slate200 : AppColors.indigo600,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              Text(
                pairText,
                softWrap: true,
                style: ContextualUsageTokens.pairTitle(
                  isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            item.headlineRule,
            softWrap: true,
            style: ContextualUsageTokens.body(
              isDark ? Colors.white70 : AppColors.slate700,
            ),
          ),
          SizedBox(height: 6.h),
          ContextTranslateBar(
            key: ValueKey('learn_rule_translate_${item.id}'),
            originalText: item.headlineRule,
            accentColor: AppColors.indigo500,
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_stats_store.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/learn_memory_shutter_card.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/learn_pattern_spotlight.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/learn_trouble_words_card.dart';

/// Interactive Learn Phase screen for Speed Spelling ("Look-Cover-Flash Memory Shutter").
class SpeedSpellingLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const SpeedSpellingLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<SpeedSpellingLearnScreen> createState() =>
      _SpeedSpellingLearnScreenState();
}

class _SpeedSpellingLearnScreenState extends State<SpeedSpellingLearnScreen> {
  final ScrollController _scrollController = ScrollController();
  late final SpeedSpellingLearnController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SpeedSpellingLearnController();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _controller.loadCurriculum(
      level: widget.level,
      assetLoader: widget.assetLoader,
    );
  }

  @override
  void dispose() {
    PhaseTtsHelper.stopAll(stopService: true);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onNext() {
    _controller.next(() {
      ElitePhaseHelper.completePhase(
        context,
        gameType: 'speedSpelling',
        level: widget.level,
        phase: 'learn',
        onOverrideComplete: widget.onOverrideComplete,
      );
    });
    if (mounted) {
      ElitePhaseHelper.resetScroll(context, _scrollController);
    }
  }

  void _onPrevious() {
    _controller.previous();
    ElitePhaseHelper.resetScroll(context, _scrollController);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, isLoading, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _controller.currentIndex,
          builder: (context, currentIndex, _) {
            return ValueListenableBuilder<List<SpeedSpellingLearnItem>>(
              valueListenable: _controller.items,
              builder: (context, items, _) {
                final hasError = _controller.errorMessage.value != null;
                final isLast =
                    items.isNotEmpty && currentIndex >= items.length - 1;
                return LearnPhaseScaffold(
                  title: 'Speed Spelling',
                  gameType: 'speedSpelling',
                  level: widget.level,
                  isLoading: isLoading,
                  isActionEnabled: !isLoading && !hasError && items.isNotEmpty,
                  actionLabel: isLast ? 'START PRACTICE' : 'NEXT WORD',
                  onComplete: _onNext,
                  onPrevious: (!isLoading && currentIndex > 0)
                      ? _onPrevious
                      : null,
                  child: _buildBody(context, isLoading, items, currentIndex),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isLoading,
    List<SpeedSpellingLearnItem> items,
    int currentIndex,
  ) {
    if (isLoading) {
      return const GameShimmerLoading(
        includeHeader: false,
        includeFooter: false,
        primaryColor: CategoryColors.eliteMastery,
      );
    }

    return ValueListenableBuilder<String?>(
      valueListenable: _controller.errorMessage,
      builder: (context, errorMessage, _) {
        if (errorMessage != null || items.isEmpty) {
          return GameErrorView(
            message: errorMessage ?? 'No spelling cards found for this level.',
            primaryColor: CategoryColors.eliteMastery,
            onRetry: () => _controller.loadCurriculum(
              level: widget.level,
              assetLoader: widget.assetLoader,
            ),
          );
        }

        final item = items[currentIndex.clamp(0, items.length - 1)];
        final categoryInk = ElitePhaseHelper.accentInk(
          context,
          CategoryColors.accessibleAccent(
            CategoryColors.eliteMastery,
            isDark: true,
          ),
          CategoryColors.eliteMasteryDark,
        );

        return PhaseScrollbar(
          controller: _scrollController,
          category: 'elite_mastery',
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ValueListenableBuilder<List<SpeedSpellingTroubleWord>>(
                  valueListenable: _controller.troubleWords,
                  builder: (context, trouble, _) => LearnTroubleWordsCard(
                    troubleWords: trouble,
                    onSpeakWord: _controller.playWordAudio,
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: CategoryColors.eliteMastery.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        'Word ${currentIndex + 1} of ${items.length}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: categoryInk,
                        ),
                      ),
                    ),
                    ValueListenableBuilder<Set<String>>(
                      valueListenable: _controller.recalledIds,
                      builder: (context, recalled, _) {
                        final allChecked =
                            items.isNotEmpty && recalled.length == items.length;
                        final emeraldInk = ElitePhaseHelper.accentInk(
                          context,
                          AppColors.emerald500,
                          AppColors.emerald600,
                        );
                        return Text(
                          allChecked
                              ? 'All ${items.length} practiced!'
                              : '${recalled.length}/${items.length} practiced',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: allChecked
                                ? emeraldInk
                                : ElitePhaseHelper.mutedInk(context),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _controller.activeGroupIndex,
                    _controller.isShutterClosed,
                    _controller.isSlowAudio,
                  ]),
                  builder: (context, _) {
                    return LearnPatternSpotlight(
                      item: item,
                      activeGroupIndex: _controller.activeGroupIndex.value,
                      isShutterClosed: _controller.isShutterClosed.value,
                      isSlowAudio: _controller.isSlowAudio.value,
                      onSelectGroup: _controller.selectPatternGroup,
                      onPlayAudio: () => _controller.playWordAudio(item.word),
                      onToggleSpeed: _controller.toggleAudioSpeed,
                    );
                  },
                ),
                SizedBox(height: 12.h),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _controller.isShutterClosed,
                    _controller.selectedShutterChoice,
                    _controller.isShutterCorrect,
                    _controller.shutterShakeCount,
                  ]),
                  builder: (context, _) {
                    return LearnMemoryShutterCard(
                      item: item,
                      isShutterClosed: _controller.isShutterClosed.value,
                      selectedChoice: _controller.selectedShutterChoice.value,
                      isShutterCorrect: _controller.isShutterCorrect.value,
                      shakeCount: _controller.shutterShakeCount.value,
                      onToggleShutter: _controller.toggleShutter,
                      onAnswerShutter: _controller.answerShutterPrompt,
                      onPlayContext: () =>
                          _controller.playWordAudio(item.realLifeContext),
                      onSpeakWord: _controller.playWordAudio,
                    );
                  },
                ),
                SizedBox(height: 16.h),
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/practice_chunk_pool.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/practice_sound_beat_rail.dart';

/// Interactive Practice Phase screen for Speed Spelling ("Sound-Beat Chunk Forge").
class SpeedSpellingPracticeScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const SpeedSpellingPracticeScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<SpeedSpellingPracticeScreen> createState() =>
      _SpeedSpellingPracticeScreenState();
}

class _SpeedSpellingPracticeScreenState
    extends State<SpeedSpellingPracticeScreen> {
  final ScrollController _scrollController = ScrollController();
  late final SpeedSpellingPracticeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SpeedSpellingPracticeController();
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

  void _onPrimaryAction() {
    if (_controller.isVerifiedCorrect.value) {
      _controller.next(() {
        ElitePhaseHelper.completePhase(
          context,
          gameType: 'speedSpelling',
          level: widget.level,
          phase: 'practice',
          onOverrideComplete: widget.onOverrideComplete,
        );
      });
      if (mounted) {
        ElitePhaseHelper.resetScroll(context, _scrollController);
      }
    } else {
      _controller.checkAnswer();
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
        _controller.placedPoolIndices,
        _controller.isVerifiedCorrect,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final items = _controller.items.value;
        final currentIndex = _controller.currentIndex.value;
        final hasError = _controller.errorMessage.value != null;
        final item = _controller.currentItem;
        final isVerified = _controller.isVerifiedCorrect.value;
        final isLast = items.isNotEmpty && currentIndex >= items.length - 1;
        final canPressAction =
            !isLoading &&
            !hasError &&
            item != null &&
            (isVerified || _controller.isAllBeatsFilled);
        final actionLabel = isVerified
            ? (isLast ? 'START MASTERY' : 'NEXT WORD')
            : 'CHECK WORD';

        return PracticePhaseScaffold(
          title: 'Speed Spelling Practice',
          gameType: 'speedSpelling',
          level: widget.level,
          currentExerciseIndex: currentIndex,
          totalExercises: items.isEmpty ? 1 : items.length,
          isLoading: isLoading,
          isHintAvailable:
              item != null && item.hint.isNotEmpty && !isVerified && !isLoading,
          onHint:
              (item != null &&
                  item.hint.isNotEmpty &&
                  !isVerified &&
                  !isLoading)
              ? _controller.toggleHint
              : null,
          actionLabel: actionLabel,
          isActionEnabled: canPressAction,
          onComplete: _onPrimaryAction,
          child: _buildBody(context, isLoading, items, currentIndex),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isLoading,
    List<SpeedSpellingPracticeItem> items,
    int currentIndex,
  ) {
    if (isLoading) {
      return const GameShimmerLoading(
        includeHeader: false,
        includeFooter: false,
        primaryColor: CategoryColors.eliteMastery,
      );
    }

    final errorMessage = _controller.errorMessage.value;
    if (errorMessage != null || items.isEmpty) {
      return GameErrorView(
        message: errorMessage ?? 'No practice exercises found for this level.',
        primaryColor: CategoryColors.eliteMastery,
        onRetry: () => _controller.loadCurriculum(
          level: widget.level,
          assetLoader: widget.assetLoader,
        ),
      );
    }

    final item = items[currentIndex.clamp(0, items.length - 1)];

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
            ValueListenableBuilder<bool>(
              valueListenable: _controller.showHint,
              builder: (context, showHint, _) {
                if (!showHint ||
                    _controller.isVerifiedCorrect.value ||
                    item.hint.trim().isEmpty) {
                  return const SizedBox.shrink();
                }
                final categoryInk = ElitePhaseHelper.accentInk(
                  context,
                  CategoryColors.accessibleAccent(
                    CategoryColors.eliteMastery,
                    isDark: true,
                  ),
                  CategoryColors.eliteMasteryDark,
                );
                return Container(
                  key: const Key('practice_hint_banner'),
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.all(12.r),
                  decoration: ElitePhaseHelper.cardDecoration(
                    context,
                    borderAccent: CategoryColors.eliteMastery,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_rounded,
                            size: 16.sp,
                            color: categoryInk,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              item.hint,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                color: ElitePhaseHelper.primaryInk(context),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4.h),
                      PhaseTranslateBar(
                        buttonKey: const Key('practice_hint_translate_button'),
                        originalText: item.hint,
                        accentColor: categoryInk,
                        label: 'Translate hint',
                        minTouchTarget: 48,
                        stopAudioOnToggle: true,
                      ),
                    ],
                  ),
                );
              },
            ),
            ListenableBuilder(
              listenable: Listenable.merge([
                _controller.placedPoolIndices,
                _controller.activeBeatIndex,
                _controller.lockedCorrectBeats,
                _controller.highlightedWrongBeats,
                _controller.isVerifiedCorrect,
                _controller.isSlowAudio,
                _controller.shakeCount,
              ]),
              builder: (context, _) {
                return PracticeSoundBeatRail(
                  item: item,
                  placedPoolIndices: _controller.placedPoolIndices.value,
                  activeBeatIndex: _controller.activeBeatIndex.value,
                  lockedCorrectBeats: _controller.lockedCorrectBeats.value,
                  highlightedWrongBeats:
                      _controller.highlightedWrongBeats.value,
                  isVerifiedCorrect: _controller.isVerifiedCorrect.value,
                  isSlowAudio: _controller.isSlowAudio.value,
                  shakeCount: _controller.shakeCount.value,
                  onPlayWord: () => _controller.playAudio(item.word),
                  onToggleSpeed: _controller.toggleAudioSpeed,
                  onPlayAnchor: (anchor) =>
                      _controller.playAudio('As in: $anchor'),
                  onTapBeatSlot: _controller.tapBeatSlot,
                );
              },
            ),
            SizedBox(height: 14.h),
            ListenableBuilder(
              listenable: Listenable.merge([
                _controller.placedPoolIndices,
                _controller.isVerifiedCorrect,
                _controller.coachingNote,
              ]),
              builder: (context, _) {
                return PracticeChunkPool(
                  item: item,
                  placedPoolIndices: _controller.placedPoolIndices.value,
                  isVerifiedCorrect: _controller.isVerifiedCorrect.value,
                  coachingNote: _controller.coachingNote.value,
                  onTapChunk: _controller.tapPoolChunk,
                  onPlaySentence: () =>
                      _controller.playAudio(item.completedSentence),
                );
              },
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }
}

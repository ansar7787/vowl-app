import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_phase_data_source.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_learn_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_tts_helper.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_highlighter_card.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_reply_check_card.dart';

/// Interactive Learn screen for Context Clues:
/// Swipe Highlighter & Margin Note + Real-Life Reply Check.
class ContextCluesLearnScreen extends StatefulWidget {
  final int level;
  final AssetBundle? assetBundle;
  final ContextCluesPhaseDataSource? dataSource;

  const ContextCluesLearnScreen({
    super.key,
    required this.level,
    this.assetBundle,
    this.dataSource,
  });

  @override
  State<ContextCluesLearnScreen> createState() =>
      _ContextCluesLearnScreenState();
}

class _ContextCluesLearnScreenState extends State<ContextCluesLearnScreen> {
  late final ContextCluesLearnController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _didStartLoad = false;
  bool _wasClueUnlocked = false;

  @override
  void initState() {
    super.initState();
    _controller = ContextCluesLearnController(dataSource: widget.dataSource);
    _controller.isClueUnlocked.addListener(_onClueUnlockChanged);
    unawaited(ContextCluesTtsHelper.preWarmConfiguredLanguages());
  }

  void _onClueUnlockChanged() {
    final unlocked = _controller.isClueUnlocked.value;
    if (unlocked && !_wasClueUnlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final pos = _scrollController.position;
        if (pos.maxScrollExtent <= 0) return;
        final target = (_scrollController.offset + 140.h).clamp(
          0.0,
          pos.maxScrollExtent,
        );
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        if (reduceMotion) {
          _scrollController.jumpTo(target);
        } else {
          _scrollController.animateTo(
            target,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
    _wasClueUnlocked = unlocked;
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
    _controller.isClueUnlocked.removeListener(_onClueUnlockChanged);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _onContinue() {
    _hapticSelection();
    ContextCluesTtsHelper.stopAll();
    final moved = _controller.nextItem();
    if (moved) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }
    if (!moved) {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'contextClues',
        level: widget.level,
        phase: 'learn',
      );
    }
  }

  void _onPrevious() {
    _hapticSelection();
    ContextCluesTtsHelper.stopAll();
    _controller.previousItem();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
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
        _controller.paintedIndices,
        _controller.isClueUnlocked,
        _controller.nudgeMessage,
        _controller.helperGlossMessage,
        _controller.selectedReplyIndex,
        _controller.isReplyCorrect,
        _controller.shakeTick,
      ]),
      builder: (context, _) {
        final loading = _controller.isLoading.value;
        final errorMsg = _controller.errorMessage.value;
        final items = _controller.items.value;
        final index = _controller.currentIndex.value;
        final item = _controller.currentItem;
        final isLast = items.isNotEmpty && index >= items.length - 1;
        final canProceed =
            !loading &&
            errorMsg == null &&
            item != null &&
            _controller.isClueUnlocked.value &&
            (item.replyOptions.isEmpty || _controller.isReplyCorrect.value);

        return LearnPhaseScaffold(
          title: loading || items.isEmpty
              ? 'Context Clues'
              : 'Context Clues (${index + 1}/${items.length})',
          gameType: 'contextClues',
          level: widget.level,
          isLoading: loading,
          isActionEnabled: canProceed,
          actionLabel: isLast ? 'Start Practice' : 'Next Word',
          onPrevious: index > 0 && errorMsg == null ? _onPrevious : null,
          onDisabledActionTap: () {
            if (item == null || errorMsg != null) return;
            if (!_controller.isClueUnlocked.value) {
              _controller.nudgeMessage.value =
                  'Highlight the clue words (or tap Show Clue) first.';
              _controller.shakeTick.value++;
            } else {
              _controller.shakeTick.value++;
            }
          },
          onComplete: _onContinue,
          child: loading
              ? const VocabularyPhaseShimmer(primaryColor: CategoryColors.vocabulary)
              : errorMsg != null || item == null
              ? GameErrorView(
                  message:
                      errorMsg ??
                      'Could not load Context Clues Learn exercises.',
                  primaryColor: AppColors.indigo500,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LearnHighlighterCard(
                        item: item,
                        paintedIndices: _controller.paintedIndices.value,
                        isClueUnlocked: _controller.isClueUnlocked.value,
                        nudgeMessage: _controller.nudgeMessage.value,
                        helperGlossMessage:
                            _controller.helperGlossMessage.value,
                        shakeTick: _controller.shakeTick.value,
                        onPaintToken: (tokenIdx) {
                          _hapticSelection();
                          _controller.paintToken(tokenIdx);
                        },
                        onAssistReveal: () {
                          _hapticSelection();
                          _controller.revealAllCluesAssist();
                        },
                      ),
                      if (_controller.isClueUnlocked.value &&
                          item.replyOptions.isNotEmpty) ...[
                        SizedBox(height: 14.h),
                        LearnReplyCheckCard(
                          item: item,
                          selectedIndex: _controller.selectedReplyIndex.value,
                          onSelectReply: (replyIdx) {
                            _hapticSelection();
                            _controller.selectReply(replyIdx);
                          },
                        ),
                      ],
                      SizedBox(height: 16.h),
                    ],
                  ),
                ),
                ),
        );
      },
    );
  }
}

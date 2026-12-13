import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import '../widgets/story_break_link_board.dart';
import '../widgets/story_learn_header_card.dart';
import '../widgets/story_translate_bar.dart';

/// Fresh Learn Phase screen for Story Builder ("Break & Link Lab").
class StoryBuilderLearnScreen extends StatefulWidget {
  final int level;
  final Future<String> Function(String path)? assetLoader;
  final VoidCallback? onOverrideComplete;

  const StoryBuilderLearnScreen({
    super.key,
    required this.level,
    this.assetLoader,
    this.onOverrideComplete,
  });

  @override
  State<StoryBuilderLearnScreen> createState() =>
      _StoryBuilderLearnScreenState();
}

class _StoryBuilderLearnScreenState extends State<StoryBuilderLearnScreen> {
  final ScrollController _scrollController = ScrollController();

  final ValueNotifier<bool> _isLoading = ValueNotifier(true);
  final ValueNotifier<String?> _errorMessage = ValueNotifier(null);
  final ValueNotifier<int> _currentIndex = ValueNotifier(0);
  final ValueNotifier<List<int>> _order = ValueNotifier(const [0, 1, 2, 3]);
  final ValueNotifier<int?> _activeLinkIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> _exploredLinks = ValueNotifier(const {0});
  final ValueNotifier<bool> _hasExploredStory = ValueNotifier(false);
  final ValueNotifier<int> _shakeCount = ValueNotifier(0);

  List<LearnStoryItem> _items = const [];

  @override
  void initState() {
    super.initState();
    unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());
    _loadCurriculum();
  }

  @override
  void dispose() {
    ElitePhaseHelper.stopAudio();
    _scrollController.dispose();
    _isLoading.dispose();
    _errorMessage.dispose();
    _currentIndex.dispose();
    _order.dispose();
    _activeLinkIndex.dispose();
    _exploredLinks.dispose();
    _hasExploredStory.dispose();
    _shakeCount.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    _isLoading.value = true;
    _errorMessage.value = null;
    try {
      final rawQuests = await ElitePhaseHelper.loadQuests(
        gameType: 'storyBuilder',
        phase: 'learn',
        level: widget.level,
        assetLoader: widget.assetLoader,
      );
      final parsed = rawQuests
          .map((q) => LearnStoryItem.fromJson(q, widget.level))
          .where((item) => item.lines.length >= 2)
          .toList();
      if (!mounted) return;
      if (parsed.isEmpty) {
        _errorMessage.value =
            'No story lessons are available for this level yet.';
        _isLoading.value = false;
        return;
      }
      _items = parsed;
      _resetForStoryIndex(0);
      _isLoading.value = false;
    } catch (_) {
      if (!mounted) return;
      _errorMessage.value =
          'Could not load this story lesson right now. Please try again.';
      _isLoading.value = false;
    }
  }

  void _resetForStoryIndex(int index) {
    final count = _items[index].lines.length;
    _currentIndex.value = index;
    _order.value = List<int>.generate(count, (i) => i);
    _activeLinkIndex.value = _items[index].links.isNotEmpty ? 0 : null;
    _exploredLinks.value = _items[index].links.isNotEmpty
        ? const {0}
        : const {};
    _hasExploredStory.value = _items[index].links.isEmpty;
  }

  void _onLinkTap(int index) {
    ElitePhaseHelper.playSelectionHaptic();
    _activeLinkIndex.value = index;
    _exploredLinks.value = {..._exploredLinks.value, index};
    _hasExploredStory.value = true;
  }

  void _onSwapTap(int boundaryIndex) {
    ElitePhaseHelper.playSelectionHaptic();
    _hasExploredStory.value = true;
    final nextOrder = StoryBuilderController.swapAdjacent(
      _order.value,
      boundaryIndex,
    );
    _order.value = nextOrder;
    if (!StoryBuilderController.isNaturalOrder(nextOrder)) {
      _shakeCount.value++;
    }
  }

  void _onRestoreOrder() {
    ElitePhaseHelper.playStepFeedback();
    final count = _items[_currentIndex.value].lines.length;
    _order.value = List<int>.generate(count, (i) => i);
  }

  void _onNext() {
    ElitePhaseHelper.stopAudio();
    ElitePhaseHelper.playStepFeedback();
    if (_currentIndex.value < _items.length - 1) {
      _resetForStoryIndex(_currentIndex.value + 1);
      ElitePhaseHelper.resetScroll(context, _scrollController);
    } else {
      ElitePhaseHelper.completePhase(
        context,
        gameType: 'storyBuilder',
        level: widget.level,
        phase: 'learn',
        onOverrideComplete: widget.onOverrideComplete,
      );
    }
  }

  void _onPrevious() {
    if (_currentIndex.value <= 0) return;
    ElitePhaseHelper.stopAudio();
    _resetForStoryIndex(_currentIndex.value - 1);
    ElitePhaseHelper.resetScroll(context, _scrollController);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _isLoading,
        _errorMessage,
        _currentIndex,
        _hasExploredStory,
      ]),
      builder: (context, _) {
        final isLoading = _isLoading.value;
        final error = _errorMessage.value;
        final index = _currentIndex.value;
        final hasItems = _items.isNotEmpty && error == null;
        final exploredStory = _hasExploredStory.value;
        final isLast = hasItems && index >= _items.length - 1;

        return LearnPhaseScaffold(
          title: 'Story Builder',
          gameType: 'storyBuilder',
          level: widget.level,
          isLoading: isLoading,
          isActionEnabled: hasItems && exploredStory,
          actionLabel: !hasItems
              ? 'Loading stories'
              : (!exploredStory
                    ? 'Tap a link or swap to continue'
                    : (isLast ? 'Continue to Practice' : 'Next Story')),
          onComplete: _onNext,
          onPrevious: hasItems && index > 0 ? _onPrevious : null,
          child: _buildBody(
            context: context,
            isLoading: isLoading,
            error: error,
            index: index,
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required bool isLoading,
    required String? error,
    required int index,
  }) {
    if (isLoading) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          children: [
            ShimmerLoading.rounded(
              width: double.infinity,
              height: 84.h,
              borderRadius: 16,
            ),
            SizedBox(height: 14.h),
            for (var i = 0; i < 4; i++) ...[
              ShimmerLoading.rounded(
                width: double.infinity,
                height: 62.h,
                borderRadius: 14,
              ),
              SizedBox(height: 10.h),
            ],
          ],
        ),
      );
    }

    if (error != null || _items.isEmpty) {
      return GameErrorView(
        message: error ?? 'Could not load story lessons.',
        onRetry: _loadCurriculum,
      );
    }

    final item = _items[index];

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
            ValueListenableBuilder<Set<int>>(
              valueListenable: _exploredLinks,
              builder: (context, explored, _) => StoryLearnHeaderCard(
                item: item,
                storyIndex: index,
                totalStories: _items.length,
                exploredLinkCount: explored.length,
                onListen: () {
                  final liveText = [
                    for (final i in _order.value)
                      if (i >= 0 && i < item.lines.length) item.lines[i],
                  ].join(' ');
                  ElitePhaseHelper.playAudio(
                    liveText.isNotEmpty ? liveText : item.fullStoryText,
                    speed: 0.44,
                  );
                },
              ),
            ),
            SizedBox(height: 12.h),
            ListenableBuilder(
              listenable: Listenable.merge([
                _order,
                _activeLinkIndex,
                _exploredLinks,
                _shakeCount,
              ]),
              builder: (context, _) {
                final warning = StoryBuilderController.swapWarningFor(
                  item,
                  _order.value,
                );
                return StoryBreakLinkBoard(
                  item: item,
                  order: _order.value,
                  activeLinkIndex: _activeLinkIndex.value,
                  exploredLinks: _exploredLinks.value,
                  swapWarning: warning,
                  shakeCount: _shakeCount.value,
                  onLinkTap: _onLinkTap,
                  onSwapTap: _onSwapTap,
                  onRestoreOrder: _onRestoreOrder,
                );
              },
            ),
            if (item.takeaway.isNotEmpty) ...[
              SizedBox(height: 14.h),
              Container(
                key: const Key('learn_takeaway_card'),
                padding: EdgeInsets.all(14.r),
                decoration: ElitePhaseHelper.cardDecoration(
                  context,
                  borderAccent: AppColors.teal400,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: 18.r,
                          color: ElitePhaseHelper.accentInk(
                            context,
                            AppColors.teal400,
                            AppColors.emerald600,
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            item.takeaway,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.5.sp,
                              height: 1.45,
                              color: ElitePhaseHelper.primaryInk(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    StoryTranslateBar(
                      text: item.takeaway,
                      label: 'Translate takeaway',
                      accentColor: ElitePhaseHelper.accentInk(
                        context,
                        AppColors.teal400,
                        AppColors.emerald600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            StoryTranslateBar(
              text: item.fullStoryText,
              label: 'Translate full story',
              margin: EdgeInsets.only(top: 10.h),
            ),
            SizedBox(height: 14.h),
          ],
        ),
      ),
    );
  }
}

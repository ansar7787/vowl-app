import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/academic_word_tts.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_learn_controller.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_learn_logic_strip.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_learn_precision_lens.dart';

/// Learn Phase screen for Academic Word ("Field Study Deck").
class AcademicWordLearnScreen extends StatefulWidget {
  final int level;
  final AssetBundle? bundle;
  final AcademicWordRepository? repository;
  final AcademicLearnLoader? loader;
  final VoidCallback? onPhaseComplete;

  const AcademicWordLearnScreen({
    super.key,
    required this.level,
    this.bundle,
    this.repository,
    this.loader,
    this.onPhaseComplete,
  });

  @override
  State<AcademicWordLearnScreen> createState() =>
      _AcademicWordLearnScreenState();
}

class _AcademicWordLearnScreenState extends State<AcademicWordLearnScreen> {
  late final AcademicWordLearnController _controller;
  late final bool _ownsProgressStore =
      !di.sl.isRegistered<AcademicWordProgressStore>();
  late final AcademicWordProgressStore _progressStore = _ownsProgressStore
      ? AcademicWordProgressStore()
      : di.sl<AcademicWordProgressStore>();
  final ScrollController _scrollController = ScrollController();
  Timer? _syllableTimer;

  @override
  void initState() {
    super.initState();
    final repo =
        widget.repository ??
        (widget.bundle != null
            ? AssetAcademicWordRepository(
                assetLoader: widget.bundle!.loadString,
              )
            : null);
    _controller = AcademicWordLearnController(
      repository: repo,
      loader: widget.loader,
    );
    AcademicWordTts.preWarm();
    _initSession();
  }

  Future<void> _initSession() async {
    await _progressStore.load();
    await _controller.load(widget.level, progressStore: _progressStore);
  }

  @override
  void dispose() {
    _syllableTimer?.cancel();
    AcademicWordTts.stop();
    _scrollController.dispose();
    if (_ownsProgressStore) {
      _progressStore.dispose();
    }
    _controller.dispose();
    super.dispose();
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _hapticFeedback(bool correct) {
    if (!di.sl.isRegistered<HapticService>()) return;
    if (correct) {
      di.sl<HapticService>().success();
    } else {
      di.sl<HapticService>().error();
    }
  }

  void _speak(String text) => AcademicWordTts.speak(text);

  void _handleSyllableTap(AcademicLearnItem item, int index) {
    _hapticSelection();
    _controller.setSpeakingSyllable(index);
    _speak(item.syllables[index]);
    _syllableTimer?.cancel();
    _syllableTimer = Timer(const Duration(milliseconds: 550), () {
      if (mounted) _controller.setSpeakingSyllable(null);
    });
  }

  void _handleStripTap(AcademicLearnItem item, int slot) {
    _hapticSelection();
    _controller.selectStripSlot(slot);
    final phrase = switch (slot) {
      0 => item.logicStrip.subject,
      1 => item.logicStrip.action,
      _ => item.logicStrip.target,
    };
    _speak(phrase);
  }

  void _handleNextOrFinish() {
    AcademicWordTts.stop();
    final total = _controller.items.value.length;
    if (_controller.currentIndex.value < total - 1) {
      _hapticSelection();
      _controller.nextWord();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      return;
    }

    _hapticFeedback(true);
    VocabularyPhaseNavigator.completePhase(
      context,
      category: AcademicWordConstants.category,
      gameType: AcademicWordConstants.gameType,
      level: widget.level,
      phase: 'learn',
      onOverrideComplete: widget.onPhaseComplete,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme(
      AcademicWordConstants.category,
      level: widget.level,
    );
    final primaryColor = theme.primaryColor;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.isLoading,
        _controller.errorMessage,
        _controller.items,
        _controller.currentIndex,
        _controller.activeStripSlot,
        _controller.activeLensTab,
        _controller.speakingSyllable,
        _controller.quickCheckSelected,
        _controller.hideWordForRecall,
        _progressStore.weakWords,
      ]),
      builder: (context, _) {
        final isLoading = _controller.isLoading.value;
        final error = _controller.errorMessage.value;
        final items = _controller.items.value;
        final index = _controller.currentIndex.value;
        final item = _controller.currentItem;

        final actionLabel = items.isEmpty
            ? 'Start Practice'
            : (index < items.length - 1
                  ? 'Next Word (${index + 1}/${items.length})'
                  : 'Start Practice');

        return LearnPhaseScaffold(
          title: 'Study Words',
          gameType: AcademicWordConstants.gameType,
          level: widget.level,
          isLoading: isLoading,
          actionLabel: actionLabel,
          isActionEnabled: !isLoading && error == null && item != null,
          onPrevious: (!isLoading && index > 0)
              ? () {
                  AcademicWordTts.stop();
                  _hapticSelection();
                  _controller.previousWord();
                  if (_scrollController.hasClients) {
                    _scrollController.jumpTo(0);
                  }
                }
              : null,
          onComplete: _handleNextOrFinish,
          child: _buildBody(
            isLoading: isLoading,
            error: error,
            item: item,
            index: index,
            total: items.length,
            primaryColor: primaryColor,
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required bool isLoading,
    required String? error,
    required AcademicLearnItem? item,
    required int index,
    required int total,
    required Color primaryColor,
  }) {
    if (isLoading) {
      return VocabularyPhaseShimmer(
        key: const Key('academic_learn_shimmer'),
        primaryColor: primaryColor,
      );
    }

    if (error != null || item == null) {
      return GameErrorView(
        key: const Key('academic_learn_error'),
        message: error ?? 'Could not load study words.',
        onRetry: () =>
            _controller.load(widget.level, progressStore: _progressStore),
      );
    }

    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.lowAnimationModeOverride.value;

    final cards = Column(
      key: ValueKey<String>(item.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AcademicLearnLogicStrip(
          item: item,
          primaryColor: primaryColor,
          activeStripSlot: _controller.activeStripSlot.value,
          speakingSyllable: _controller.speakingSyllable.value,
          isWeakTarget:
              item.isReviewTarget || _progressStore.isWeakWord(item.word),
          hideWordForRecall: _controller.hideWordForRecall.value,
          onToggleHideWord: () {
            _hapticSelection();
            _controller.toggleHideWordForRecall();
          },
          onSlotSelected: (slot) => _handleStripTap(item, slot),
          onSpeakWord: () {
            _hapticSelection();
            _speak(item.word);
          },
          onSpeakSyllable: (i) => _handleSyllableTap(item, i),
        ),
        SizedBox(height: 12.h),
        AcademicLearnPrecisionLens(
          item: item,
          primaryColor: primaryColor,
          activeTab: _controller.activeLensTab.value,
          quickCheckSelected: _controller.quickCheckSelected.value,
          onTabChanged: (tab) {
            AcademicWordTts.stop();
            _hapticSelection();
            _controller.selectLensTab(tab);
          },
          onSpeakSentence: () {
            _hapticSelection();
            _speak(item.exampleSentence);
          },
          onQuickCheckTap: (optIdx) {
            _controller.submitQuickCheck(optIdx);
            _hapticFeedback(
              optIdx == item.lookalikeContrast.quickCheckAnswerIndex,
            );
          },
        ),
      ],
    );

    return VocabularyScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(
          horizontal: AcademicWordConstants.horizontalPadding.w,
          vertical: 12.h,
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LearnProgressPills(
            total: total,
            currentIndex: index,
            primaryColor: primaryColor,
          ),
          SizedBox(height: 12.h),
          reduceMotion
              ? cards
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  child: cards,
                ),
          SizedBox(height: 16.h),
        ],
      ),
      ),
    );
  }
}

class _LearnProgressPills extends StatelessWidget {
  final int total;
  final int currentIndex;
  final Color primaryColor;

  const _LearnProgressPills({
    required this.total,
    required this.currentIndex,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Text(
          'Word ${currentIndex + 1} of $total',
          style: AcademicWordType.label(primaryColor),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Row(
            children: List.generate(total, (i) {
              final active = i <= currentIndex;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 6.h,
                  margin: EdgeInsets.only(right: i < total - 1 ? 6.w : 0),
                  decoration: BoxDecoration(
                    color: active
                        ? primaryColor
                        : AcademicWordPalette.cardBorder(isDark),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

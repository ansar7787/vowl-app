import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import '../../data/services/flashcard_curriculum_service.dart';
import '../widgets/flashcard_cluster_contrast_card.dart';
import '../widgets/flashcard_learn_view.dart';
import '../widgets/flashcard_vault_sheet.dart';

/// 2026 Interactive Learn Phase screen for Vocabulary Flashcards.
///
/// Features the tactile Discovery Deck with Tap-to-Speak Syllable Chips,
/// stressed syllable highlights, natural collocations, and the Nuance Contrast Matrix.
class FlashcardsLearnScreen extends StatefulWidget {
  final int level;

  const FlashcardsLearnScreen({super.key, required this.level});

  @override
  State<FlashcardsLearnScreen> createState() => _FlashcardsLearnScreenState();
}

class _FlashcardsLearnScreenState extends State<FlashcardsLearnScreen> {
  final ValueNotifier<bool> _isFlippedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isSpeakingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> _ttsInterruptNotifier = ValueNotifier<int>(0);
  final ScrollController _scrollController = ScrollController();
  final ScrollController _contrastScrollController = ScrollController();
  Timer? _speechTimer;

  List<PhasedQuest> _quests = const [];
  bool _isLoading = true;
  int _currentIndex = 0;
  bool _showContrastMatrix = false;
  double _horizontalDragDelta = 0;
  final Set<int> _flippedIndices = <int>{};

  @override
  void initState() {
    super.initState();
    _loadLearnQuests();
    _warmUpTtsEngine();
  }

  void _warmUpTtsEngine() {
    if (di.sl.isRegistered<TtsService>()) {
      // Pre-warm native audio pipeline asynchronously for older/budget devices
      try {
        final _ = di.sl<TtsService>().engineStatus;
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _speechTimer?.cancel();
    _scrollController.dispose();
    _contrastScrollController.dispose();
    _isFlippedNotifier.dispose();
    _isSpeakingNotifier.dispose();
    _ttsInterruptNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadLearnQuests() async {
    final quests = await FlashcardCurriculumService().getLearnQuests(
      widget.level,
    );
    if (mounted) {
      setState(() {
        _quests = quests;
        _isLoading = false;
      });
    }
  }

  void _speakText(String text, {double rate = 0.44}) {
    // Cancel any active STT session before TTS speaks so speaker audio never leaks into the mic.
    _ttsInterruptNotifier.value++;
    if (di.sl.isRegistered<TtsService>()) {
      try {
        _speechTimer?.cancel();
        _isSpeakingNotifier.value = true;
        di.sl<TtsService>().speak(text, rate: rate);
        final durationMs = rate < 0.35 ? 2200 : 1400;
        _speechTimer = Timer(Duration(milliseconds: durationMs), () {
          if (mounted) _isSpeakingNotifier.value = false;
        });
      } catch (_) {
        if (mounted) _isSpeakingNotifier.value = false;
      }
    }
  }

  void _flipCard() {
    HapticFeedback.lightImpact();
    final nextFlipped = !_isFlippedNotifier.value;
    _isFlippedNotifier.value = nextFlipped;
    if (nextFlipped && !_flippedIndices.contains(_currentIndex)) {
      setState(() {
        _flippedIndices.add(_currentIndex);
      });
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
  }

  void _previousWord() {
    if (_currentIndex > 0) {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      }
      setState(() {
        _currentIndex--;
        _isFlippedNotifier.value = false;
      });
      VocabularyScrollbar.resetOffset(context, _scrollController);
    }
  }

  void _nextWord() {
    if (!_flippedIndices.contains(_currentIndex)) {
      _flipCard();
      return;
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    if (_currentIndex < _quests.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlippedNotifier.value = false;
      });
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else if (!_showContrastMatrix && _quests.length > 1) {
      setState(() {
        _showContrastMatrix = true;
      });
    } else {
      _finishLearnPhase();
    }
  }

  void _finishLearnPhase() {
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'flashcards',
      level: widget.level,
      phase: 'learn',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return LearnPhaseScaffold(
        title: 'Word Discovery',
        gameType: 'flashcards',
        level: widget.level,
        isLoading: true,
        isActionEnabled: false,
        onComplete: () {},
        child: const VocabularyPhaseShimmer(primaryColor: CategoryColors.vocabulary),
      );
    }

    final quest = _quests.isNotEmpty ? _quests[_currentIndex] : null;
    if (quest == null) {
      return LearnPhaseScaffold(
        title: 'Word Discovery',
        gameType: 'flashcards',
        level: widget.level,
        onComplete: _finishLearnPhase,
        child: const Center(child: Text('No learning material available.')),
      );
    }

    if (_showContrastMatrix) {
      return LearnPhaseScaffold(
        title: 'Compare Level Words',
        gameType: 'flashcards',
        level: widget.level,
        actionLabel: 'Start Practice',
        onComplete: _finishLearnPhase,
        child: VocabularyScrollbar(
          controller: _contrastScrollController,
          child: SingleChildScrollView(
            controller: _contrastScrollController,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
            child: FlashcardClusterContrastCard(
              quests: _quests,
              isDark: isDark,
              onProceed: _finishLearnPhase,
              onBackToCards: () => setState(() => _showContrastMatrix = false),
            ),
          ),
        ),
      );
    }

    final hasFlippedCurrent = _flippedIndices.contains(_currentIndex);
    final isLast = _currentIndex == _quests.length - 1;
    final actionLabel = !hasFlippedCurrent
        ? 'Flip Card to Continue'
        : (isLast
              ? (_quests.length > 1 ? 'Compare Words' : 'Start Practice')
              : 'Next Word');

    return LearnPhaseScaffold(
      title: 'Word ${_currentIndex + 1} of ${_quests.length}',
      gameType: 'flashcards',
      level: widget.level,
      actionLabel: actionLabel,
      actions: [
        IconButton(
          key: const ValueKey('btn_memory_vault'),
          icon: const Icon(Icons.bookmark_added_rounded),
          color: isDark ? AppColors.indigo400 : AppColors.indigo600,
          tooltip: 'Word Bank',
          onPressed: () => FlashcardVaultSheet.show(context),
        ),
      ],
      onComplete: _nextWord,
      child: VocabularyScrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_quests.length > 1) ...[
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: ScaleButton(
                    onTap: () => setState(() => _showContrastMatrix = true),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.slate800
                            : AppColors.indigo500.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: isDark
                              ? AppColors.slate700
                              : AppColors.indigo500.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 14.r,
                            color: isDark
                                ? AppColors.indigo400
                                : AppColors.indigo600,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Compare Words',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.indigo400
                                  : AppColors.indigo600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (details) {
                _horizontalDragDelta += details.primaryDelta ?? 0;
              },
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -200 || _horizontalDragDelta < -40) {
                  if (!_flippedIndices.contains(_currentIndex)) {
                    _flipCard();
                  } else {
                    _nextWord();
                  }
                } else if (velocity > 200 || _horizontalDragDelta > 40) {
                  _previousWord();
                }
                _horizontalDragDelta = 0;
              },
              onHorizontalDragCancel: () {
                _horizontalDragDelta = 0;
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: KeyedSubtree(
                  key: ValueKey('flashcard_$_currentIndex'),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _isFlippedNotifier,
                    builder: (context, isFlipped, _) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: _isSpeakingNotifier,
                        builder: (context, isSpeaking, _) {
                          return FlashcardLearnView(
                            quest: quest,
                            isFlipped: isFlipped,
                            isSpeaking: isSpeaking,
                            isDark: isDark,
                            onFlip: _flipCard,
                            ttsInterruptSignal: _ttsInterruptNotifier,
                            clusterIndex: _currentIndex,
                            clusterTotal: _quests.length,
                            onSpeakSyllable: (syllable) =>
                                _speakText(syllable, rate: 0.28),
                            onSpeakFullWord: () {
                              if (quest.word != null) {
                                _speakText(quest.word!, rate: 0.44);
                              }
                            },
                            onSpeakSlowWord: () {
                              if (quest.word != null) {
                                _speakText(quest.word!, rate: 0.28);
                              }
                            },
                            onSpeakExample: () {
                              if (quest.example != null) {
                                _speakText(quest.example!);
                              }
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';
import 'package:vowl/features/vocabulary/topic_vocab/domain/entities/topic_practice_quest.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_category_tray.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_fusion_tile.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_practice_celebration_card.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_word_peek_sheet.dart';

/// Guided active recall screen for Topic Vocab ("Practice: Word Groups").
/// Features interactive category trays where learners categorize vocabulary
/// items with real-time semantic anchoring, TTS audio, and coaching tips.
class TopicVocabPracticeScreen extends StatefulWidget {
  final int level;
  final List<TopicPracticeQuest>? initialQuests;

  const TopicVocabPracticeScreen({
    super.key,
    required this.level,
    this.initialQuests,
  });

  @override
  State<TopicVocabPracticeScreen> createState() =>
      _TopicVocabPracticeScreenState();
}

class _TopicVocabPracticeScreenState extends State<TopicVocabPracticeScreen> {
  int _currentIndex = 0;
  List<TopicPracticeQuest> _quests = [];
  bool _isLoading = true;

  int _activeCategoryIndex = 0;
  final Map<int, List<String>> _placedWords = {};
  List<String> _poolWords = [];
  String? _coachingMessage;
  bool _isCoachingHint = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    VocabularyTtsHelper.stopAll(stopService: true);
    _scrollController.dispose();
    super.dispose();
  }

  late final HapticService _hapticService = di.sl.isRegistered<HapticService>()
      ? di.sl<HapticService>()
      : HapticService();

  @override
  void initState() {
    super.initState();
    unawaited(VocabularyTtsHelper.preWarmConfiguredLanguages());
    if (widget.initialQuests != null && widget.initialQuests!.isNotEmpty) {
      _quests = List<TopicPracticeQuest>.from(widget.initialQuests!);
      _isLoading = false;
      _initBoardForCurrentQuest();
    } else {
      _loadCurriculum();
    }
  }

  Future<void> _loadCurriculum() async {
    try {
      final rawQuests =
          await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
            gameType: 'topicVocab',
            phase: 'practice',
            level: widget.level,
            policy: EmptyLevelPolicy.returnEmpty,
          );

      final filtered = rawQuests
          .map((q) => TopicPracticeQuest.fromJson(q))
          .toList();

      final loaded = filtered.isNotEmpty
          ? filtered
          : [TopicPracticeQuest.fallback(widget.level)];
      _setLoadedQuests(loaded);
    } catch (_) {
      _setLoadedQuests([TopicPracticeQuest.fallback(widget.level)]);
    }
  }

  void _setLoadedQuests(List<TopicPracticeQuest> loaded) {
    if (mounted) {
      setState(() {
        _quests = loaded;
        _isLoading = false;
        _initBoardForCurrentQuest();
      });
    }
  }

  void _initBoardForCurrentQuest() {
    if (_quests.isEmpty) return;
    final quest = _quests[_currentIndex];
    if (quest.boards.isEmpty) return;

    final board = quest.boards.first;
    _placedWords.clear();
    for (int i = 0; i < board.clusters.length; i++) {
      _placedWords[i] = [];
    }
    _poolWords = List<String>.from(board.tiles)..shuffle();
    _activeCategoryIndex = 0;
    _coachingMessage = null;
    _isCoachingHint = false;
  }

  int _expectedCountForCluster(TopicPracticeBoard board, int clusterIndex) {
    final words = board.clusters[clusterIndex].words;
    return words.isNotEmpty ? words.length : board.targetClusterSize;
  }

  bool get _isBoardComplete {
    if (_quests.isEmpty) return false;
    final quest = _quests[_currentIndex];
    if (quest.boards.isEmpty) return false;
    final board = quest.boards.first;
    for (int i = 0; i < board.clusters.length; i++) {
      if ((_placedWords[i]?.length ?? 0) < _expectedCountForCluster(board, i)) {
        return false;
      }
    }
    return true;
  }

  void _speak(String word) {
    VocabularyTtsHelper.speak(word);
  }

  void _handleWordTap(String word) {
    if (_quests.isEmpty) return;
    final quest = _quests[_currentIndex];
    if (quest.boards.isEmpty) return;
    final board = quest.boards.first;
    if (_activeCategoryIndex >= board.clusters.length) return;

    _speak(word);

    final activeCluster = board.clusters[_activeCategoryIndex];
    if (activeCluster.words.contains(word)) {
      _hapticService.light();
      setState(() {
        _coachingMessage = null;
        _isCoachingHint = false;
        _poolWords.remove(word);
        _placedWords[_activeCategoryIndex]?.add(word);

        if ((_placedWords[_activeCategoryIndex]?.length ?? 0) >=
            _expectedCountForCluster(board, _activeCategoryIndex)) {
          _hapticService.success();
          if (di.sl.isRegistered<SoundService>()) {
            try {
              di.sl<SoundService>().playCorrect(
                comboStep: _isBoardComplete ? 3 : 1,
              );
            } catch (_) {}
          }
          for (int i = 0; i < board.clusters.length; i++) {
            if ((_placedWords[i]?.length ?? 0) <
                _expectedCountForCluster(board, i)) {
              _activeCategoryIndex = i;
              break;
            }
          }
        }
      });
    } else {
      _hapticService.error();
      if (di.sl.isRegistered<SoundService>()) {
        try {
          di.sl<SoundService>().playSoftWrong();
        } catch (_) {}
      }
      final matching = board.clusters.firstWhere(
        (c) => c.words.contains(word),
        orElse: () => activeCluster,
      );
      setState(() {
        _isCoachingHint = false;
        _coachingMessage =
            "'$word' belongs to ${matching.categoryName}. Select that tray to place it.";
      });
    }
  }

  void _handleRemoveWord(int categoryIndex, String word) {
    _hapticService.light();
    setState(() {
      _coachingMessage = null;
      _isCoachingHint = false;
      _placedWords[categoryIndex]?.remove(word);
      if (!_poolWords.contains(word)) {
        _poolWords.add(word);
      }
      _activeCategoryIndex = categoryIndex;
    });
  }

  void _handleTileLongPress(String word) {
    if (_quests.isEmpty) return;
    final quest = _quests[_currentIndex];
    if (quest.boards.isEmpty) return;
    final board = quest.boards.first;

    String? matchedClue;
    for (int i = 0; i < board.clusters.length; i++) {
      if (board.clusters[i].words.contains(word)) {
        final clueKey = 'cat${String.fromCharCode(65 + i)}Clue';
        matchedClue = board.clues[clueKey];
        break;
      }
    }

    final theme = LevelThemeHelper.getTheme('topicVocab', level: widget.level);
    TopicWordPeekSheet.show(
      context,
      word: word,
      definition:
          matchedClue ??
          'Group this word with terms sharing a matching topic or situation.',
      accentColor: theme.primaryColor,
    );
  }

  void _handleHint() {
    if (_quests.isEmpty) return;
    final quest = _quests[_currentIndex];
    if (quest.boards.isEmpty) return;
    final board = quest.boards.first;

    _hapticService.selection();
    final activeCategoryName =
        (_activeCategoryIndex >= 0 &&
            _activeCategoryIndex < board.clusters.length)
        ? board.clusters[_activeCategoryIndex].categoryName
        : 'Current Tray';
    final clueKey = 'cat${String.fromCharCode(65 + _activeCategoryIndex)}Clue';
    final clueText =
        board.clues[clueKey] ??
        (board.clues.isNotEmpty
            ? board.clues.values.first
            : 'Look for words sharing a situation or condition.');

    setState(() {
      _isCoachingHint = true;
      _coachingMessage = '$activeCategoryName hint: $clueText';
    });
  }

  void _handleNext() {
    _hapticService.light();
    VocabularyTtsHelper.stopAll(stopService: true);
    if (_currentIndex < _quests.length - 1) {
      setState(() {
        _currentIndex++;
        _initBoardForCurrentQuest();
      });
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'topicVocab',
        level: widget.level,
        phase: 'practice',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('topicVocab', level: widget.level);
    final accentColor = theme.primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading || _quests.isEmpty) {
      return PracticePhaseScaffold(
        title: 'Practice: Word Groups',
        gameType: 'topicVocab',
        level: widget.level,
        currentExerciseIndex: 0,
        totalExercises: 1,
        isLoading: true,
        isActionEnabled: false,
        onComplete: () {},
        child: VocabularyPhaseShimmer(primaryColor: accentColor),
      );
    }

    final quest = _quests[_currentIndex];
    final board = quest.boards.first;
    final isDone = _isBoardComplete;
    final isLast = _currentIndex == _quests.length - 1;

    return PracticePhaseScaffold(
      title: 'Practice: Word Groups',
      gameType: 'topicVocab',
      level: widget.level,
      currentExerciseIndex: _currentIndex,
      totalExercises: _quests.length,
      isActionEnabled: isDone,
      actionLabel: isLast ? 'Start Mastery Challenge' : 'Next Word Group',
      onComplete: _handleNext,
      onHint: _handleHint,
      isHintAvailable: !isDone,
      child: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _coachingMessage != null
                ? Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: TopicPracticeCoachingBanner(
                      message: _coachingMessage!,
                      isHint: _isCoachingHint,
                      onDismiss: () => setState(() {
                        _coachingMessage = null;
                        _isCoachingHint = false;
                      }),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: VocabularyScrollbar(
              controller: _scrollController,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Text(
                        'Tap a category tray, then tap matching words to place them.',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ),
                    ...List.generate(board.clusters.length, (idx) {
                      final cluster = board.clusters[idx];
                      final placed = _placedWords[idx] ?? [];
                      final targetCount = _expectedCountForCluster(board, idx);
                      final isTrayComplete = placed.length >= targetCount;
                      final isTrayActive = _activeCategoryIndex == idx;

                      return TopicCategoryTray(
                        categoryName: cluster.categoryName,
                        emoji: cluster.emoji,
                        clue: board
                            .clues['cat${String.fromCharCode(65 + idx)}Clue'],
                        explanation: cluster.explanation,
                        collocations: cluster.collocations,
                        targetCount: targetCount,
                        placedWords: placed,
                        isActive: isTrayActive,
                        isCompleted: isTrayComplete,
                        accentColor: accentColor,
                        onTap: () {
                          _hapticService.selection();
                          setState(() => _activeCategoryIndex = idx);
                        },
                        onRemoveWord: (w) => _handleRemoveWord(idx, w),
                        onWordTap: _speak,
                      );
                    }),
                    SizedBox(height: 6.h),
                    if (_poolWords.isNotEmpty) ...[
                      Text(
                        'Available Words (${_poolWords.length}):',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white54 : Colors.black54,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _poolWords.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              (_poolWords.length == 3 || _poolWords.length >= 5)
                              ? 3
                              : 2,
                          crossAxisSpacing: 10.w,
                          mainAxisSpacing: 10.h,
                          childAspectRatio: 1.35,
                        ),
                        itemBuilder: (context, index) {
                          final word = _poolWords[index];
                          return TopicFusionTile(
                            key: ValueKey(word),
                            word: word,
                            isSelected: false,
                            accentColor: accentColor,
                            onTap: () => _handleWordTap(word),
                            onLongPress: () => _handleTileLongPress(word),
                          );
                        },
                      ),
                    ],
                    if (isDone) const TopicPracticeCelebrationCard(),
                    SizedBox(height: 20.h),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

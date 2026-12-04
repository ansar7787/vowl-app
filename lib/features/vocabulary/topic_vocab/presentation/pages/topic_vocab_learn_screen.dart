import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';
import 'package:vowl/features/vocabulary/topic_vocab/domain/entities/topic_learn_quest.dart';
import 'package:vowl/features/vocabulary/topic_vocab/presentation/widgets/topic_blueprint_tree.dart';

/// Zero-stress Learn Phase screen for Topic Vocab ("Topic Vocabulary").
/// Explores thematic boundaries, word definitions, phonetic pronunciations,
/// and collocations with strongly typed domain entities and no timer or life penalties.
class TopicVocabLearnScreen extends StatefulWidget {
  final int level;
  final List<TopicLearnQuest>? initialQuests;

  const TopicVocabLearnScreen({
    super.key,
    required this.level,
    this.initialQuests,
  });

  @override
  State<TopicVocabLearnScreen> createState() => _TopicVocabLearnScreenState();
}

class _TopicVocabLearnScreenState extends State<TopicVocabLearnScreen> {
  int _currentIndex = 0;
  List<TopicLearnQuest> _quests = [];
  bool _isLoading = true;
  late final PageController _pageController;
  late final HapticService _hapticService = di.sl.isRegistered<HapticService>()
      ? di.sl<HapticService>()
      : HapticService();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    unawaited(VocabularyTtsHelper.preWarmConfiguredLanguages());
    if (widget.initialQuests != null && widget.initialQuests!.isNotEmpty) {
      _quests = List.from(widget.initialQuests!);
      _isLoading = false;
    } else {
      _loadCurriculum();
    }
  }

  @override
  void dispose() {
    VocabularyTtsHelper.stopAll(stopService: true);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    try {
      final rawQuests =
          await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
            gameType: 'topicVocab',
            phase: 'learn',
            level: widget.level,
            policy: EmptyLevelPolicy.returnEmpty,
          );

      final filtered = rawQuests
          .map((q) => TopicLearnQuest.fromJson(q))
          .toList();

      if (mounted) {
        setState(() {
          _quests = filtered.isNotEmpty ? filtered : _buildFallbackQuests();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _quests = _buildFallbackQuests();
          _isLoading = false;
        });
      }
    }
  }

  List<TopicLearnQuest> _buildFallbackQuests() {
    return [
      TopicLearnQuest(
        id: 'VOC_TOPICVOCAB_L${widget.level}_LEARN_FALLBACK',
        level: widget.level,
        conceptTitle: 'Topic Words • Level ${widget.level}',
        topicEmoji: '🏷️',
        contrastInsight:
            'Compare how these words are used in different situations.',
        categories: const [
          TopicCategory(
            name: 'Core Words',
            emoji: '🔹',
            description: 'Fundamental vocabulary terms.',
            words: [
              TopicWordDetail(
                word: 'Anchor',
                ipa: '/ˈæŋ.kər/',
                definition: 'A central, stabilizing concept or object.',
                collocation: 'firm anchor',
              ),
              TopicWordDetail(
                word: 'Pillar',
                ipa: '/ˈpɪl.ər/',
                definition: 'A prominent supporting feature.',
                collocation: 'central pillar',
              ),
              TopicWordDetail(
                word: 'Bedrock',
                ipa: '/ˈbed.rɒk/',
                definition: 'The solid fundamental foundation.',
                collocation: 'solid bedrock',
              ),
            ],
          ),
          TopicCategory(
            name: 'Related Words',
            emoji: '🔸',
            description: 'Contextual terms in this topic.',
            words: [
              TopicWordDetail(
                word: 'Vortex',
                ipa: '/ˈvɔː.teks/',
                definition: 'A whirling mass of fluid or air.',
                collocation: 'polar vortex',
              ),
              TopicWordDetail(
                word: 'Ripple',
                ipa: '/ˈrɪp.əl/',
                definition: 'A small wave or series of waves.',
                collocation: 'ripple effect',
              ),
              TopicWordDetail(
                word: 'Current',
                ipa: '/ˈkʌr.ənt/',
                definition: 'A body of water moving in a definite direction.',
                collocation: 'ocean current',
              ),
            ],
          ),
        ],
      ),
    ];
  }

  void _handlePrevious() {
    _hapticService.light();
    VocabularyTtsHelper.stopAll(stopService: true);
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleNext() {
    _hapticService.light();
    VocabularyTtsHelper.stopAll(stopService: true);
    if (_currentIndex < _quests.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'topicVocab',
        level: widget.level,
        phase: 'learn',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = LevelThemeHelper.getTheme('topicVocab', level: widget.level);
    final accentColor = theme.primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return LearnPhaseScaffold(
        title: 'Topic Vocabulary',
        gameType: 'topicVocab',
        level: widget.level,
        isLoading: true,
        isActionEnabled: false,
        onComplete: () {},
        child: VocabularyPhaseShimmer(primaryColor: accentColor),
      );
    }

    final isLast = _currentIndex == _quests.length - 1;

    return LearnPhaseScaffold(
      title: 'Topic Vocabulary',
      gameType: 'topicVocab',
      level: widget.level,
      isActionEnabled: true,
      actionLabel: isLast
          ? 'Got It! Start Practice'
          : 'Next Category (${_currentIndex + 1}/${_quests.length})',
      onComplete: _handleNext,
      onPrevious: _currentIndex > 0 ? _handlePrevious : null,
      child: Column(
        children: [
          if (_quests.length > 1)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 2.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_quests.length, (idx) {
                  final isActive = idx == _currentIndex;
                  final isDone = idx < _currentIndex;
                  return Semantics(
                    button: true,
                    selected: isActive,
                    label: 'Category page ${idx + 1} of ${_quests.length}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _hapticService.selection();
                        VocabularyTtsHelper.stopAll(stopService: true);
                        _pageController.animateToPage(
                          idx,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 5.w,
                          vertical: 10.h,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: isActive ? 24.w : 8.w,
                          height: 5.h,
                          decoration: BoxDecoration(
                            color: isActive
                                ? accentColor
                                : (isDone
                                      ? accentColor.withValues(alpha: 0.45)
                                      : (isDark
                                            ? Colors.white24
                                            : Colors.black12)),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              itemCount: _quests.length,
              onPageChanged: (index) {
                _hapticService.selection();
                VocabularyTtsHelper.stopAll(stopService: true);
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                final quest = _quests[index];
                return TopicBlueprintTree(
                  key: ValueKey(quest.id),
                  conceptTitle: quest.conceptTitle,
                  topicEmoji: quest.topicEmoji,
                  categories: quest.categories,
                  contrastInsight: quest.contrastInsight,
                  accentColor: accentColor,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

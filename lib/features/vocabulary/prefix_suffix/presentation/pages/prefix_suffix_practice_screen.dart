import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/practice_phase_scaffold.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/presentation/controllers/prefix_suffix_controller.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/presentation/widgets/prefix_suffix_clue_banner.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/presentation/widgets/prefix_suffix_option_grid.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/presentation/widgets/prefix_suffix_translation_banner.dart';

/// Practice Phase Screen for Prefix & Suffix: "Vault Combination Cracker".
///
/// Features:
/// - Contextual missions where learners test affixes against a root word.
/// - Mechanical jamming feedback on invalid combinations with zero heart penalty.
/// - Vault unlatching on valid morphological alignment.
class PrefixSuffixPracticeScreen extends StatefulWidget {
  final int level;

  const PrefixSuffixPracticeScreen({super.key, required this.level});

  @override
  State<PrefixSuffixPracticeScreen> createState() =>
      _PrefixSuffixPracticeScreenState();
}

class _PrefixSuffixPracticeScreenState
    extends State<PrefixSuffixPracticeScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentIndex = 0;
  List<Map<String, dynamic>> _rawQuests = [];
  bool _isLoading = true;
  late final PrefixSuffixController _controller;
  bool _showHint = false;
  final Set<String> _triedWrongOptions = <String>{};

  @override
  void initState() {
    super.initState();
    _controller = PrefixSuffixController();
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
    }
    _loadCurriculum();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    TtsSpeakerButtonWidget.stopAll();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadCurriculum() async {
    try {
      final loaded = await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
        gameType: 'prefixSuffix',
        phase: 'practice',
        level: widget.level,
        policy: EmptyLevelPolicy.customFallback,
        customFallback: _buildFallbackQuests,
      );

      if (mounted) {
        setState(() {
          _rawQuests = loaded;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _rawQuests = _buildFallbackQuests();
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _buildFallbackQuests() => [
    {
      'id': 'VOC_PS_P_L${widget.level}_Q1',
      'level': widget.level,
      'rootWord': 'VIEW',
      'rootMeaning': 'To look at or inspect',
      'correctAnswer': 'PRE-',
      'options': ['PRE-', 'RE-', 'UN-', 'DIS-'],
      'contextSentence': 'We watched the movie {{gap}} before the film began.',
      'hint': 'Means before or in advance.',
      'explanation': 'PRE- combines with VIEW to create PREVIEW.',
    },
  ];

  void _onAffixSelected(String option, String correctAnswer) {
    if (_controller.isUnlocked) return;
    final isCorrect = _controller.slotAffix(option, correctAnswer);
    final normalized = option.trim().toUpperCase();
    if (!isCorrect && mounted) {
      setState(() => _triedWrongOptions.add(normalized));
    }
    if (di.sl.isRegistered<SoundService>()) {
      try {
        isCorrect
            ? di.sl<SoundService>().playCorrect()
            : di.sl<SoundService>().playSoftWrong();
      } catch (_) {}
    }
    if (di.sl.isRegistered<HapticService>()) {
      isCorrect
          ? di.sl<HapticService>().selection()
          : di.sl<HapticService>().error();
    }
  }

  void _completePhase() {
    VocabularyPhaseNavigator.completePhase(
      context,
      gameType: 'prefixSuffix',
      level: widget.level,
      phase: 'practice',
    );
  }

  void _nextWord() {
    TtsSpeakerButtonWidget.stopAll();
    if (_currentIndex < _rawQuests.length - 1) {
      setState(() {
        _currentIndex++;
        _showHint = false;
        _triedWrongOptions.clear();
        _controller.clearSlot();
      });
      VocabularyScrollbar.resetOffset(context, _scrollController);
    } else {
      _completePhase();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return PracticePhaseScaffold(
        title: 'Word Vault',
        gameType: 'prefixSuffix',
        level: widget.level,
        currentExerciseIndex: 0,
        totalExercises: 1,
        isLoading: true,
        isActionEnabled: false,
        onComplete: () {},
        child: const VocabularyPhaseShimmer(primaryColor: AppColors.amber500),
      );
    }

    final questData = _rawQuests[_currentIndex];
    final rootWord = questData['rootWord'] as String? ?? 'WORD';
    final rootMeaning = questData['rootMeaning'] as String? ?? '';
    final contextSentence =
        questData['contextSentence'] as String? ??
        questData['clueSentence'] as String? ??
        '';
    final correctAnswer =
        questData['correctAnswer'] as String? ??
        questData['targetAffix'] as String? ??
        '';
    final rawOptions =
        (questData['options'] as List<dynamic>?) ??
        (questData['tumblerWheelOptions'] as List<dynamic>?) ??
        const [];
    final options = rawOptions.map((e) => e.toString()).toList();
    final hint = questData['hint'] as String? ?? '';
    final explanation =
        questData['explanation'] as String? ??
        questData['jamExplanation'] as String? ??
        '';

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isUnlocked = _controller.isUnlocked;
        final isJammed = _controller.isJammed;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return PracticePhaseScaffold(
          title: 'Word Vault',
          gameType: 'prefixSuffix',
          level: widget.level,
          currentExerciseIndex: _currentIndex,
          totalExercises: _rawQuests.length,
          actionLabel: _currentIndex < _rawQuests.length - 1
              ? 'Next Question'
              : 'Start Mastery',
          isActionEnabled: isUnlocked,
          onComplete: isUnlocked ? _nextWord : () {},
          child: VocabularyScrollbar(
            controller: _scrollController,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Column(
                children: [
                  // Vault Clue Banner
                  PrefixSuffixClueBanner(
                    rootWord: rootWord,
                    rootMeaning: rootMeaning,
                    contextSentence: contextSentence,
                    slottedAffix: _controller.slottedAffix,
                    targetWord: questData['targetWord'] as String?,
                    isJammed: isJammed,
                    isUnlocked: isUnlocked,
                  ),
                  PrefixSuffixTranslationBanner(
                    originalText: contextSentence.replaceAll('{{gap}}', '___'),
                    isDark: isDark,
                    accentColor: AppColors.indigo500,
                    label: 'Clue Sentence',
                  ),
                  SizedBox(height: 10.h),

                  // Dial Selection Prompt with Practice Reassurance
                  Text(
                    isUnlocked
                        ? 'Word unlocked! Great job.'
                        : (isJammed
                              ? 'Not quite — no hearts lost, try another!'
                              : 'Select the matching affix:'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: isUnlocked
                          ? (isDark
                                ? AppColors.emerald400
                                : AppColors.emerald600)
                          : (isJammed
                                ? (isDark
                                      ? AppColors.amber400
                                      : AppColors.amber600)
                                : (isDark
                                      ? AppColors.slate400
                                      : AppColors.slate600)),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // Affix Option Buttons
                  PrefixSuffixOptionGrid(
                    options: options,
                    slottedAffix: _controller.slottedAffix,
                    triedWrongOptions: _triedWrongOptions,
                    isUnlocked: isUnlocked,
                    isJammed: isJammed,
                    onSelect: (option) =>
                        _onAffixSelected(option, correctAnswer),
                  ),
                  SizedBox(height: 16.h),

                  // Pedagogical Explanation on unlock
                  if (isUnlocked && explanation.isNotEmpty) ...[
                    PrefixSuffixTranslationBanner(
                      originalText: explanation,
                      isDark: isDark,
                      accentColor: AppColors.emerald500,
                      label: 'Explanation Breakdown',
                    ),
                    SizedBox(height: 10.h),
                  ],

                  // Unlimited Hint Button
                  if (!isUnlocked && hint.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        _controller.useHint();
                        setState(() => _showHint = true);
                      },
                      icon: Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 18.sp,
                        color: isDark ? AppColors.amber400 : AppColors.amber600,
                      ),
                      label: Text(
                        _showHint ? 'Hint: $hint' : 'Need a hint?',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.amber400
                              : AppColors.amber600,
                        ),
                      ),
                    ),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_vault_store.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_learn_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_action_timeline.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_bridge_card.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_split_tester.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_tricky_vault_banner.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_vault_quiz_sheet.dart';

/// Learn phase for Phrasal Verbs: Action Timeline & Literal-to-Idiom Bridge.
class PhrasalVerbsLearnScreen extends StatefulWidget {
  final int level;
  final Future<List<PhrasalLearnItem>> Function(int level)? loader;
  final VoidCallback? onCompleted;

  const PhrasalVerbsLearnScreen({
    super.key,
    required this.level,
    this.loader,
    this.onCompleted,
  });

  @override
  State<PhrasalVerbsLearnScreen> createState() =>
      _PhrasalVerbsLearnScreenState();
}

class _PhrasalVerbsLearnScreenState extends State<PhrasalVerbsLearnScreen> {
  late final PhrasalVerbsLearnController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = PhrasalVerbsLearnController(customLoader: widget.loader);
    _controller.load(widget.level);
    _controller.loadTrickyVault();
    if (di.sl.isRegistered<TtsService>()) {
      try {
        unawaited(di.sl<TtsService>().preWarm(locale: 'en-US'));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handlePrevious() {
    _controller.previousVerb();
    VocabularyScrollbar.resetOffset(context, _scrollController);
  }

  void _handleComplete() {
    if (!_controller.nextVerb()) {
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'phrasalVerbs',
        level: widget.level,
        phase: 'learn',
        onOverrideComplete: widget.onCompleted,
      );
    } else {
      VocabularyScrollbar.resetOffset(context, _scrollController);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = LevelThemeHelper.getTheme(
      'vocabulary',
      level: widget.level,
    ).primaryColor;

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, isLoading, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: _controller.errorMessage,
          builder: (context, errorMessage, _) {
            return ValueListenableBuilder<List<PhrasalLearnItem>>(
              valueListenable: _controller.items,
              builder: (context, items, _) {
                return ValueListenableBuilder<int>(
                  valueListenable: _controller.currentIndex,
                  builder: (context, currentIndex, _) {
                    final hasItems =
                        !isLoading && errorMessage == null && items.isNotEmpty;
                    final isLast = hasItems && currentIndex >= items.length - 1;

                    return LearnPhaseScaffold(
                      title: 'Phrasal Verbs',
                      gameType: 'phrasalVerbs',
                      level: widget.level,
                      isLoading: isLoading,
                      isActionEnabled: hasItems,
                      actionLabel: isLast ? 'Start Practice' : 'Next Verb',
                      onPrevious: hasItems && currentIndex > 0
                          ? _handlePrevious
                          : null,
                      onComplete: _handleComplete,
                      actions: hasItems
                          ? [
                              Center(
                                child: Padding(
                                  padding: EdgeInsets.only(right: 12.w),
                                  child: Text(
                                    '${currentIndex + 1}/${items.length}',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w700,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                            ]
                          : null,
                      child: _buildBody(
                        isLoading: isLoading,
                        errorMessage: errorMessage,
                        items: items,
                        currentIndex: currentIndex,
                        primaryColor: primaryColor,
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBody({
    required bool isLoading,
    required String? errorMessage,
    required List<PhrasalLearnItem> items,
    required int currentIndex,
    required Color primaryColor,
  }) {
    if (isLoading) {
      return VocabularyPhaseShimmer(primaryColor: primaryColor);
    }

    if (errorMessage != null || items.isEmpty) {
      return GameErrorView(
        message: errorMessage ?? 'Unable to load phrasal verbs right now.',
        primaryColor: primaryColor,
        onRetry: () => _controller.load(widget.level),
      );
    }

    final item = items[currentIndex.clamp(0, items.length - 1)];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return VocabularyScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Column(
              children: [
                Row(
                  children: List.generate(items.length, (i) {
                    final active = i <= currentIndex;
                    return Expanded(
                      child: Container(
                        height: 4.h,
                        margin: EdgeInsets.symmetric(horizontal: 2.w),
                        decoration: BoxDecoration(
                          color: active
                              ? primaryColor
                              : (isDark
                                    ? AppColors.slate800
                                    : AppColors.slate200),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                      ),
                    );
                  }),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Tap a word ending to see how the meaning changes.',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                  ),
                ),
              ],
            ),
          ),
          ValueListenableBuilder<List<TrickyVerbEntry>>(
            valueListenable: _controller.trickyVerbs,
            builder: (context, tricky, _) {
              return LearnTrickyVaultBanner(
                entries: tricky,
                primaryColor: primaryColor,
                onSpeak: _controller.speak,
                onDismissEntry: _controller.dismissTrickyVerb,
                onStartQuiz: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useRootNavigator: true,
                    useSafeArea: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20.r),
                      ),
                    ),
                    builder: (_) => LearnVaultQuizSheet(
                      entries: tricky,
                      primaryColor: primaryColor,
                      onSpeak: _controller.speak,
                      onMastered: _controller.dismissTrickyVerb,
                    ),
                  );
                },
              );
            },
          ),
          ValueListenableBuilder<int>(
            valueListenable: _controller.selectedParticleIndex,
            builder: (context, selectedParticleIdx, _) {
              return LearnActionTimeline(
                item: item,
                selectedIndex: selectedParticleIdx,
                primaryColor: primaryColor,
                onSelectParticle: _controller.selectParticle,
                onSpeak: _controller.speak,
              );
            },
          ),
          SizedBox(height: 12.h),
          ValueListenableBuilder<bool>(
            valueListenable: _controller.showIdiomMode,
            builder: (context, showIdiom, _) {
              return LearnBridgeCard(
                bridge: item.physicalVsIdiom,
                commonMistake: item.commonMistake,
                showIdiom: showIdiom,
                primaryColor: primaryColor,
                onToggleMode: _controller.toggleIdiomMode,
                onSpeak: _controller.speak,
              );
            },
          ),
          SizedBox(height: 12.h),
          ValueListenableBuilder<LearnSplitMode>(
            valueListenable: _controller.splitMode,
            builder: (context, splitMode, _) {
              return ValueListenableBuilder<bool>(
                valueListenable: _controller.showPronounTrap,
                builder: (context, showTrap, _) {
                  return LearnSplitTester(
                    item: item,
                    splitMode: splitMode,
                    showPronounTrap: showTrap,
                    primaryColor: primaryColor,
                    onSelectMode: _controller.setSplitMode,
                    onToggleTrap: _controller.togglePronounTrap,
                    onSpeak: _controller.speak,
                  );
                },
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

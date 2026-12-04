import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/learn_phase_scaffold.dart';
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_phase_navigator.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_phase_shimmer.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_scrollbar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_confusable_drawer.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_split_curtain_card.dart';

/// Interactive Learn phase screen for Antonym Search: Split-Curtain Wipe Card.
class AntonymSearchLearnScreen extends StatefulWidget {
  final int level;

  const AntonymSearchLearnScreen({super.key, required this.level});

  @override
  State<AntonymSearchLearnScreen> createState() =>
      _AntonymSearchLearnScreenState();
}

class _AntonymSearchLearnScreenState extends State<AntonymSearchLearnScreen> {
  late final AntonymLearnController _controller;
  final ScrollController _scrollController = ScrollController();
  bool _didStartLoad = false;

  @override
  void initState() {
    super.initState();
    _controller = AntonymLearnController();
    unawaited(AntonymTtsHelper.preWarmConfiguredLanguages());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartLoad) {
      _didStartLoad = true;
      _controller.loadLevel(
        widget.level,
        bundle: DefaultAssetBundle.of(context),
      );
    }
  }

  @override
  void dispose() {
    AntonymTtsHelper.stopAll();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onActionPressed() {
    final moved = _controller.nextPair();
    if (moved) {
      VocabularyScrollbar.resetOffset(context, _scrollController);
      return;
    }
    if (!moved) {
      AntonymTtsHelper.stopAll();
      VocabularyPhaseNavigator.completePhase(
        context,
        gameType: 'antonymSearch',
        level: widget.level,
        phase: 'learn',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoading,
      builder: (context, loading, _) {
        if (loading) {
          return LearnPhaseScaffold(
            title: context.tr(
              'antonym_search_ui.learn_title_empty',
              fallback: 'Opposites',
            ),
            gameType: 'antonymSearch',
            level: widget.level,
            isLoading: true,
            isActionEnabled: false,
            onComplete: () {},
            child: const VocabularyPhaseShimmer(
              primaryColor: AppColors.indigo500,
            ),
          );
        }

        return ListenableBuilder(
          listenable: Listenable.merge([
            _controller.pairs,
            _controller.currentIndex,
          ]),
          builder: (context, _) {
            final pairs = _controller.pairs.value;
            final index = _controller.currentIndex.value;
            final pair = (pairs.isNotEmpty && index < pairs.length)
                ? pairs[index]
                : null;
            final isLast = pairs.isEmpty || index >= pairs.length - 1;

            return LearnPhaseScaffold(
              title: pairs.isEmpty
                  ? context.tr(
                      'antonym_search_ui.learn_title_empty',
                      fallback: 'Opposites',
                    )
                  : context.tr(
                      'antonym_search_ui.learn_title_progress',
                      args: ['${index + 1}', '${pairs.length}'],
                      fallback: 'Opposites (${index + 1}/${pairs.length})',
                    ),
              gameType: 'antonymSearch',
              level: widget.level,
              onPrevious: index > 0
                  ? () {
                      _controller.previousPair();
                      VocabularyScrollbar.resetOffset(
                        context,
                        _scrollController,
                      );
                    }
                  : null,
              onComplete: _onActionPressed,
              actionLabel: isLast
                  ? context.tr(
                      'antonym_search_ui.learn_cta_start_practice',
                      fallback: 'Start Practice',
                    )
                  : context.tr(
                      'antonym_search_ui.learn_cta_next_pair',
                      fallback: 'Next Pair',
                    ),
              child: pair == null
                  ? Center(
                      child: Text(
                        context.tr(
                          'antonym_search_ui.learn_empty',
                          fallback: 'No learn content available.',
                        ),
                      ),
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
                            _LearnPairHeaderStrip(
                              totalPairs: pairs.length,
                              currentIndex: index,
                              cefr: pair.cefr,
                              isDark: isDark,
                            ),
                            SizedBox(height: 10.h),
                            ListenableBuilder(
                              listenable: Listenable.merge([
                                _controller.curtainFraction,
                                _controller.hasExploredOpposite,
                              ]),
                              builder: (context, _) {
                                return LearnSplitCurtainCard(
                                  pair: pair,
                                  curtainFraction:
                                      _controller.curtainFraction.value,
                                  hasExploredOpposite:
                                      _controller.hasExploredOpposite.value,
                                  onDragUpdateFraction:
                                      _controller.updateCurtain,
                                  onDragEnd: _controller.releaseCurtainDrag,
                                  onSnapSide: (opp) => _controller.snapCurtain(
                                    showOpposite: opp,
                                  ),
                                  onSpeak: _controller.speak,
                                );
                              },
                            ),
                            SizedBox(height: 16.h),
                            ValueListenableBuilder<bool>(
                              valueListenable: _controller.showConfusable,
                              builder: (context, expanded, _) {
                                final langCode =
                                    di.sl.isRegistered<LocaleService>()
                                    ? di
                                          .sl<LocaleService>()
                                          .currentLocale
                                          .languageCode
                                    : 'en';
                                return LearnConfusableDrawer(
                                  confusableWord: pair.confusableWord,
                                  confusableNote: pair.confusableNote,
                                  nativeTip: pair.nativeTip,
                                  cefr: pair.cefr,
                                  noteLanguageCode: langCode,
                                  localizedConfusableNote: pair
                                      .localizedConfusableNote(langCode),
                                  localizedNativeTip: pair.localizedNativeTip(
                                    langCode,
                                  ),
                                  isExpanded: expanded,
                                  onToggle: _controller.toggleConfusable,
                                );
                              },
                            ),
                            SizedBox(height: 16.h),
                          ],
                        ),
                      ),
                    ),
            );
          },
        );
      },
    );
  }
}

class _LearnPairHeaderStrip extends StatelessWidget {
  final int totalPairs;
  final int currentIndex;
  final String cefr;
  final bool isDark;

  const _LearnPairHeaderStrip({
    required this.totalPairs,
    required this.currentIndex,
    required this.cefr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8.w,
      runSpacing: 6.h,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(totalPairs, (i) {
            final isActive = i == currentIndex;
            final isDone = i < currentIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: EdgeInsets.only(right: 6.w),
              width: isActive ? 22.w : 8.w,
              height: 8.h,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.indigo500
                    : (isDone
                          ? AppColors.emerald500
                          : (isDark ? AppColors.slate700 : AppColors.slate300)),
                borderRadius: BorderRadius.circular(999.r),
              ),
            );
          }),
        ),
        if (cefr.isNotEmpty)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.indigo500.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: AppColors.indigo500.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              context.tr(
                'antonym_search_ui.learn_level_cefr',
                args: [cefr],
                fallback: 'Level $cefr',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.indigo400 : AppColors.indigo600,
              ),
            ),
          ),
      ],
    );
  }
}

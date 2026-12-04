import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/antonym_translatable_area.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_reality_panel.dart';

/// Interactive swipe/tab comparison card contrasting opposing words cleanly.
class LearnSplitCurtainCard extends StatefulWidget {
  final AntonymLearnPair pair;
  final double curtainFraction;
  final bool hasExploredOpposite;
  final ValueChanged<double> onDragUpdateFraction;
  final VoidCallback onDragEnd;
  final ValueChanged<bool> onSnapSide;
  final ValueChanged<String> onSpeak;

  const LearnSplitCurtainCard({
    super.key,
    required this.pair,
    required this.curtainFraction,
    this.hasExploredOpposite = false,
    required this.onDragUpdateFraction,
    required this.onDragEnd,
    required this.onSnapSide,
    required this.onSpeak,
  });

  @override
  State<LearnSplitCurtainCard> createState() => _LearnSplitCurtainCardState();
}

class _LearnSplitCurtainCardState extends State<LearnSplitCurtainCard>
    with SingleTickerProviderStateMixin {
  /// 0.0 = Word (`left`), 1.0 = Opposite (`right`).
  late final AnimationController _slideController;
  late double _targetSlide;
  bool _isDragging = false;
  bool _dragStartedOpposite = false;

  @override
  void initState() {
    super.initState();
    _targetSlide = widget.curtainFraction < 0.5 ? 1.0 : 0.0;
    _slideController = AnimationController(
      vsync: this,
      value: _targetSlide,
      duration: const Duration(milliseconds: 240),
    );
  }

  @override
  void didUpdateWidget(covariant LearnSplitCurtainCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pair != widget.pair) {
      _isDragging = false;
      _targetSlide = widget.curtainFraction < 0.5 ? 1.0 : 0.0;
      _slideController.value = _targetSlide;
      return;
    }
    if (!_isDragging &&
        oldWidget.curtainFraction != widget.curtainFraction &&
        (widget.curtainFraction == 0.0 || widget.curtainFraction == 1.0)) {
      final nextTarget = widget.curtainFraction < 0.5 ? 1.0 : 0.0;
      if (_targetSlide != nextTarget) {
        _animateToTarget(nextTarget);
      }
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      VowlMotion.lowAnimationModeOverride.value ||
      (mounted && MediaQuery.disableAnimationsOf(context));

  void _animateToTarget(double target) {
    _targetSlide = target;
    if (_reduceMotion) {
      _slideController.value = target;
      return;
    }
    _slideController.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _selectSide(bool showOpposite) {
    _animateToTarget(showOpposite ? 1.0 : 0.0);
    widget.onSnapSide(showOpposite);
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0.0;
    final bool showOpposite;
    if (velocity.abs() > 260) {
      // Natural carousel physics: swipe left (negative dx velocity) reveals Opposite.
      showOpposite = velocity < 0;
    } else {
      showOpposite = _dragStartedOpposite
          ? _slideController.value >= 0.65
          : _slideController.value >= 0.35;
    }
    _selectSide(showOpposite);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showOpposite = widget.curtainFraction < 0.5;
    final left = widget.pair.leftSide;
    final right = widget.pair.rightSide;
    final badgeDoneColor = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final badgeTodoColor = isDark
        ? AppColors.amber200
        : const Color(0xFF92400E);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AntonymTranslatableArea(
          textToTranslate: widget.pair.sceneContext,
          primaryColor: isDark ? AppColors.indigo400 : AppColors.indigo600,
          buttonSize: 18,
          builder: (context, translateAction, translatedBanner) => Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isDark ? AppColors.slate800 : AppColors.slate200,
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.pair.topicEmoji,
                      style: TextStyle(fontSize: 20.sp),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8.w,
                                  runSpacing: 4.h,
                                  children: [
                                    Text(
                                      context.tr(
                                        'antonym_search_ui.learn_scene_label',
                                        fallback: 'Situation',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.indigo400
                                            : AppColors.indigo600,
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            (widget.hasExploredOpposite
                                                    ? AppColors.emerald500
                                                    : AppColors.amber500)
                                                .withValues(
                                                  alpha: isDark ? 0.16 : 0.12,
                                                ),
                                        borderRadius: BorderRadius.circular(
                                          8.r,
                                        ),
                                      ),
                                      child: Text(
                                        widget.hasExploredOpposite
                                            ? context.tr(
                                                'antonym_search_ui.learn_both_explored',
                                                fallback: 'Both viewed ✓',
                                              )
                                            : context.tr(
                                                'antonym_search_ui.learn_compare_prompt',
                                                fallback: 'Check opposite →',
                                              ),
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11.5.sp,
                                          fontWeight: FontWeight.w600,
                                          color: widget.hasExploredOpposite
                                              ? badgeDoneColor
                                              : badgeTodoColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 6.w),
                              translateAction,
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            widget.pair.sceneContext,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.slate900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ?translatedBanner,
              ],
            ),
          ),
        ),
        SizedBox(height: 12.h),
        LearnPoleSegmentedControl(
          leftLabel: left.word,
          rightLabel: right.word,
          showOpposite: showOpposite,
          isDark: isDark,
          onSelectSide: _selectSide,
        ),
        SizedBox(height: 12.h),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            final wordPanel = LearnRealityPanel(
              key: ValueKey('learn_left_${left.word}'),
              side: left,
              badgeText: context.tr(
                'antonym_search_ui.learn_base_badge',
                fallback: 'Word',
              ),
              isOpposite: false,
              isDark: isDark,
              onSpeakWord: () => widget.onSpeak(left.word),
              onSpeakSentence: () => widget.onSpeak(left.sentence),
            );
            final oppositePanel = LearnRealityPanel(
              key: ValueKey('learn_right_${right.word}'),
              side: right,
              badgeText: context.tr(
                'antonym_search_ui.learn_opposite_badge',
                fallback: 'Opposite',
              ),
              isOpposite: true,
              isDark: isDark,
              onSpeakWord: () => widget.onSpeak(right.word),
              onSpeakSentence: () => widget.onSpeak(right.sentence),
            );

            return Semantics(
              label:
                  'Comparison card between ${left.word} and ${right.word}. Swipe left or right or tap word tabs above to switch.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: (_) {
                  _isDragging = true;
                  _dragStartedOpposite = _slideController.value >= 0.5;
                },
                onHorizontalDragUpdate: (details) {
                  if (cardWidth <= 0) return;
                  final nextSlide =
                      (_slideController.value - (details.delta.dx / cardWidth))
                          .clamp(0.0, 1.0);
                  _slideController.value = nextSlide;
                  widget.onDragUpdateFraction(1.0 - nextSlide);
                },
                onHorizontalDragEnd: _handleHorizontalDragEnd,
                onHorizontalDragCancel: () {
                  _isDragging = false;
                  _selectSide(
                    _dragStartedOpposite
                        ? _slideController.value >= 0.65
                        : _slideController.value >= 0.35,
                  );
                },
                child: AnimatedBuilder(
                  animation: _slideController,
                  builder: (context, _) {
                    final t = _slideController.value;
                    final settledWord = t <= 0.001;
                    final settledOpposite = t >= 0.999;
                    final isSliding = !settledWord && !settledOpposite;

                    return ClipRRect(
                      borderRadius: BorderRadius.circular(18.r),
                      child: Stack(
                        children: [
                          Offstage(
                            offstage: settledOpposite,
                            child: IgnorePointer(
                              ignoring: isSliding || settledOpposite,
                              child: FractionalTranslation(
                                translation: settledWord
                                    ? Offset.zero
                                    : Offset(-t * 1.04, 0),
                                child: wordPanel,
                              ),
                            ),
                          ),
                          Offstage(
                            offstage: settledWord,
                            child: IgnorePointer(
                              ignoring: isSliding || settledWord,
                              child: FractionalTranslation(
                                translation: settledOpposite
                                    ? Offset.zero
                                    : Offset((1.0 - t) * 1.04, 0),
                                child: oppositePanel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
        SizedBox(height: 8.h),
        Text(
          context.tr(
            'antonym_search_ui.learn_drag_hint',
            fallback: 'Swipe card or tap a word above to compare',
          ),
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
      ],
    );
  }
}

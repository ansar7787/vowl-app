import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_card_surface.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_situation_card.dart';

/// Mastery Phase "Rapid Idiom Swipe Rush" interactive card deck & controls.
class IdiomsMasterySwipeDeck extends StatefulWidget {
  final VocabularyQuest quest;
  final int currentCardIndex;
  final Set<int> eliminatedIndices;
  final int remainingCount;
  final int comboStreak;
  final int shakeCount;
  final bool showHintBanner;
  final bool isAnswered;
  final bool isCompact;
  final double? minHeight;
  final Color primaryColor;
  final VoidCallback onSwipeLeftPass;
  final VoidCallback onSwipeRightLock;
  final ValueChanged<String>? onSpeak;

  const IdiomsMasterySwipeDeck({
    super.key,
    required this.quest,
    required this.currentCardIndex,
    required this.eliminatedIndices,
    required this.remainingCount,
    required this.comboStreak,
    required this.shakeCount,
    required this.showHintBanner,
    required this.isAnswered,
    required this.isCompact,
    this.minHeight,
    required this.primaryColor,
    required this.onSwipeLeftPass,
    required this.onSwipeRightLock,
    this.onSpeak,
  });

  @override
  State<IdiomsMasterySwipeDeck> createState() => _IdiomsMasterySwipeDeckState();
}

class _IdiomsMasterySwipeDeckState extends State<IdiomsMasterySwipeDeck>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _dragOffsetX = ValueNotifier(0.0);
  late final AnimationController _snapController;
  double _snapStartOffset = 0.0;
  static const double _swipeThreshold = 72.0;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addListener(_onSnapTick);
  }

  void _onSnapTick() {
    final t = Curves.easeOutCubic.transform(_snapController.value);
    _dragOffsetX.value = _snapStartOffset * (1.0 - t);
  }

  @override
  void didUpdateWidget(covariant IdiomsMasterySwipeDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentCardIndex != widget.currentCardIndex ||
        oldWidget.quest.id != widget.quest.id ||
        widget.isAnswered) {
      _snapController.stop();
      _dragOffsetX.value = 0.0;
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    _dragOffsetX.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _snapController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.isAnswered) return;
    _dragOffsetX.value = (_dragOffsetX.value + details.delta.dx).clamp(
      -160.0,
      160.0,
    );
  }

  void _snapBackToCenter() {
    if (VowlMotion.shouldReduceMotion(context) ||
        _dragOffsetX.value.abs() < 1.0) {
      _dragOffsetX.value = 0.0;
      return;
    }
    _snapStartOffset = _dragOffsetX.value;
    _snapController.forward(from: 0.0);
  }

  void _onDragEnd(DragEndDetails details) {
    if (widget.isAnswered) {
      _dragOffsetX.value = 0.0;
      return;
    }
    final dx = _dragOffsetX.value;
    final vx = details.velocity.pixelsPerSecond.dx;

    if (dx <= -_swipeThreshold || vx < -550) {
      _dragOffsetX.value = 0.0;
      widget.onSwipeLeftPass();
    } else if (dx >= _swipeThreshold || vx > 550) {
      _dragOffsetX.value = 0.0;
      widget.onSwipeRightLock();
    } else {
      _snapBackToCenter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final options = widget.quest.options ?? const <String>[];
    final hasCard =
        widget.currentCardIndex >= 0 &&
        widget.currentCardIndex < options.length;
    final topLabel = hasCard ? options[widget.currentCardIndex] : '';

    final deckDepthSpace = widget.remainingCount > 2
        ? 12.h
        : (widget.remainingCount > 1 ? 6.h : 0.0);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.minHeight ?? 0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IdiomsMasterySituationCard(
                quest: widget.quest,
                comboStreak: widget.comboStreak,
                isCompact: widget.isCompact,
                isAnswered: widget.isAnswered,
                primaryColor: widget.primaryColor,
                onSpeak: widget.onSpeak,
              ),
              if (widget.showHintBanner &&
                  (widget.quest.hint?.isNotEmpty ?? false)) ...[
                SizedBox(height: 10.h),
                IdiomsMasteryHintBanner(hint: widget.quest.hint!),
              ],
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              vertical: widget.isCompact ? 10.h : 14.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDeckGuideRow(isDark),
                SizedBox(height: 10.h),
                Padding(
                  padding: EdgeInsets.only(bottom: deckDepthSpace),
                  child: ShakeableWrapper(
                    shakeCount: widget.shakeCount,
                    duration: const Duration(milliseconds: 220),
                    offset: 5.0,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (widget.remainingCount > 2)
                          _buildBackDeckLayer(
                            insetX: 18.w,
                            offsetY: 10.h,
                            isDark: isDark,
                            alpha: 0.10,
                          ),
                        if (widget.remainingCount > 1)
                          _buildBackDeckLayer(
                            insetX: 9.w,
                            offsetY: 5.h,
                            isDark: isDark,
                            alpha: 0.18,
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<double>(
                              valueListenable: _dragOffsetX,
                              builder: (context, dx, _) {
                                final angle = (dx / 320.0).clamp(-0.16, 0.16);
                                return GestureDetector(
                                  onHorizontalDragStart: _onDragStart,
                                  onHorizontalDragUpdate: _onDragUpdate,
                                  onHorizontalDragEnd: _onDragEnd,
                                  onHorizontalDragCancel: _snapBackToCenter,
                                  child: Transform.translate(
                                    offset: Offset(dx, 0),
                                    child: Transform.rotate(
                                      angle: angle,
                                      child: IdiomsMasteryCardSurface(
                                        label: topLabel,
                                        primaryColor: widget.primaryColor,
                                        isDark: isDark,
                                        isCompact: widget.isCompact,
                                        showPassStamp: dx < -20,
                                        showLockStamp: dx > 20,
                                        stampIntensity:
                                            (dx.abs() / _swipeThreshold).clamp(
                                              0.0,
                                              1.0,
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IdiomsMasteryActionButtons(
            isAnswered: widget.isAnswered,
            onSwipeLeftPass: widget.onSwipeLeftPass,
            onSwipeRightLock: widget.onSwipeRightLock,
          ),
        ],
      ),
    );
  }

  Widget _buildBackDeckLayer({
    required double insetX,
    required double offsetY,
    required bool isDark,
    required double alpha,
  }) {
    return Positioned(
      top: offsetY,
      bottom: -offsetY,
      left: insetX,
      right: insetX,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : AppColors.slate50,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: widget.primaryColor.withValues(alpha: alpha),
          ),
        ),
      ),
    );
  }

  Widget _buildDeckGuideRow(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            context.tr(
              'idioms_game.swipe_guide',
              fallback: 'Swipe left to skip, right to choose',
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...List.generate(widget.remainingCount.clamp(0, 4), (i) {
              return Container(
                width: i == 0 ? 10.w : 5.w,
                height: 5.h,
                margin: EdgeInsets.only(right: 3.w),
                decoration: BoxDecoration(
                  color: i == 0
                      ? widget.primaryColor
                      : (isDark ? AppColors.slate700 : AppColors.slate300),
                  borderRadius: BorderRadius.circular(3.r),
                ),
              );
            }),
            SizedBox(width: 4.w),
            Text(
              '${widget.remainingCount} left',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: widget.primaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

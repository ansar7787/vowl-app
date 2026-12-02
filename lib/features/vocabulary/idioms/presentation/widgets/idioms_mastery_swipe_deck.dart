import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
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
  final Color primaryColor;
  final VoidCallback onSwipeLeftPass;
  final VoidCallback onSwipeRightLock;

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
    required this.primaryColor,
    required this.onSwipeLeftPass,
    required this.onSwipeRightLock,
  });

  @override
  State<IdiomsMasterySwipeDeck> createState() => _IdiomsMasterySwipeDeckState();
}

class _IdiomsMasterySwipeDeckState extends State<IdiomsMasterySwipeDeck> {
  final ValueNotifier<double> _dragOffsetX = ValueNotifier(0.0);
  static const double _swipeThreshold = 72.0;

  @override
  void didUpdateWidget(covariant IdiomsMasterySwipeDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentCardIndex != widget.currentCardIndex ||
        oldWidget.quest.id != widget.quest.id ||
        widget.isAnswered) {
      _dragOffsetX.value = 0.0;
    }
  }

  @override
  void dispose() {
    _dragOffsetX.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.isAnswered) return;
    _dragOffsetX.value = (_dragOffsetX.value + details.delta.dx).clamp(
      -160.0,
      160.0,
    );
  }

  void _onDragEnd(DragEndDetails details) {
    if (widget.isAnswered) {
      _dragOffsetX.value = 0.0;
      return;
    }
    final dx = _dragOffsetX.value;
    final vx = details.velocity.pixelsPerSecond.dx;
    _dragOffsetX.value = 0.0;

    if (dx <= -_swipeThreshold || vx < -550) {
      widget.onSwipeLeftPass();
    } else if (dx >= _swipeThreshold || vx > 550) {
      widget.onSwipeRightLock();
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IdiomsMasterySituationCard(
          quest: widget.quest,
          comboStreak: widget.comboStreak,
          isCompact: widget.isCompact,
          primaryColor: widget.primaryColor,
        ),
        if (widget.showHintBanner &&
            (widget.quest.hint?.isNotEmpty ?? false)) ...[
          SizedBox(height: 10.h),
          IdiomsMasteryHintBanner(hint: widget.quest.hint!),
        ],
        SizedBox(height: widget.isCompact ? 12.h : 16.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'SWIPE LEFT TO PASS • RIGHT TO LOCK IN',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '${widget.remainingCount} left',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                color: widget.primaryColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        ShakeableWrapper(
          shakeCount: widget.shakeCount,
          duration: const Duration(milliseconds: 220),
          offset: 5.0,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: _dragOffsetX,
              builder: (context, dx, _) {
                final angle = (dx / 320.0).clamp(-0.18, 0.18);
                return GestureDetector(
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.rotate(
                      angle: angle,
                      child: _buildSwipeCardSurface(
                        label: topLabel,
                        isDark: isDark,
                        showPassStamp: dx < -24,
                        showLockStamp: dx > 24,
                        stampIntensity: (dx.abs() / _swipeThreshold).clamp(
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
        SizedBox(height: widget.isCompact ? 12.h : 16.h),
        _buildActionControls(isDark),
      ],
    );
  }

  Widget _buildSwipeCardSurface({
    required String label,
    required bool isDark,
    required bool showPassStamp,
    required bool showLockStamp,
    required double stampIntensity,
  }) {
    final borderColor = showLockStamp
        ? AppColors.emerald500
        : (showPassStamp
              ? AppColors.amber500
              : widget.primaryColor.withValues(alpha: 0.35));

    return Container(
      constraints: BoxConstraints(minHeight: widget.isCompact ? 124.h : 148.h),
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: borderColor, width: 2.0),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: isDark ? 0.18 : 0.12),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'DOES THIS IDIOM FIT?',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: widget.primaryColor,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: widget.isCompact ? 20.sp : 22.sp,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ],
          ),
          if (showPassStamp)
            Positioned(
              top: 0,
              right: 0,
              child: Opacity(
                opacity: stampIntensity,
                child: _stampBadge('PASS', AppColors.amber500),
              ),
            ),
          if (showLockStamp)
            Positioned(
              top: 0,
              left: 0,
              child: Opacity(
                opacity: stampIntensity,
                child: _stampBadge('LOCK IN', AppColors.emerald500),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stampBadge(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.sp,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _buildActionControls(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: ScaleButton(
            onTap: widget.isAnswered ? null : widget.onSwipeLeftPass,
            child: Container(
              constraints: BoxConstraints(minHeight: 52.h),
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.16 : 0.1,
                ),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.close_rounded,
                    color: AppColors.amber500,
                    size: 20.r,
                  ),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      'Pass',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.amber200 : AppColors.amber900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: ScaleButton(
            onTap: widget.isAnswered ? null : widget.onSwipeRightLock,
            child: Container(
              constraints: BoxConstraints(minHeight: 52.h),
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              decoration: BoxDecoration(
                color: AppColors.emerald500,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_rounded, color: Colors.white, size: 20.r),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      'Lock In',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

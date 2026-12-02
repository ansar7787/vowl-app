import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Tactile 2-card velocity swipe stack for Mastery.
///
/// Users drag/fling the active context card left toward [leftPole] or right
/// toward [rightPole], with live tilt physics and directional stamp badges.
class MasterySwipeStackDeck extends StatefulWidget {
  final String sentence;
  final bool hasNextCard;
  final String leftPole;
  final String rightPole;
  final List<String> evidenceWords;
  final bool hintUsed;
  final bool isLocked;
  final int shakeCount;
  final Color primaryColor;
  final ValueChanged<String> onSwiped;
  final bool isDark;
  final String cardKeyId;

  const MasterySwipeStackDeck({
    super.key,
    required this.sentence,
    required this.hasNextCard,
    required this.leftPole,
    required this.rightPole,
    required this.evidenceWords,
    required this.hintUsed,
    required this.isLocked,
    required this.shakeCount,
    required this.primaryColor,
    required this.onSwiped,
    required this.isDark,
    required this.cardKeyId,
  });

  @override
  State<MasterySwipeStackDeck> createState() => _MasterySwipeStackDeckState();
}

class _MasterySwipeStackDeckState extends State<MasterySwipeStackDeck> {
  final ValueNotifier<double> _dragDx = ValueNotifier(0.0);

  @override
  void didUpdateWidget(covariant MasterySwipeStackDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardKeyId != widget.cardKeyId ||
        oldWidget.shakeCount != widget.shakeCount) {
      _dragDx.value = 0.0;
    }
  }

  @override
  void dispose() {
    _dragDx.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final swipeThreshold = 68.w;

    return ShakeableWrapper(
      shakeCount: widget.shakeCount,
      offset: 5.0,
      duration: const Duration(milliseconds: 240),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.hasNextCard)
            Positioned(
              left: 10.w,
              right: 10.w,
              bottom: -8.h,
              child: Container(
                height: 36.h,
                decoration: BoxDecoration(
                  color: widget.isDark
                      ? AppColors.slate800.withValues(alpha: 0.7)
                      : AppColors.slate200.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(18.r),
                ),
              ),
            ),
          ValueListenableBuilder<double>(
            valueListenable: _dragDx,
            builder: (context, dx, _) {
              final angle = reduceMotion
                  ? 0.0
                  : (dx / 320.w).clamp(-0.14, 0.14);
              final draggingRight = dx > 18.w;
              final draggingLeft = dx < -18.w;

              return GestureDetector(
                    key: Key('mastery_swipe_card_${widget.cardKeyId}'),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: widget.isLocked
                        ? null
                        : (details) {
                            _dragDx.value = (_dragDx.value + details.delta.dx)
                                .clamp(-140.w, 140.w);
                          },
                    onHorizontalDragEnd: widget.isLocked
                        ? null
                        : (details) {
                            final vx = details.velocity.pixelsPerSecond.dx;
                            final currentDx = _dragDx.value;
                            if (currentDx <= -swipeThreshold || vx <= -420) {
                              _dragDx.value = 0.0;
                              widget.onSwiped(widget.leftPole);
                            } else if (currentDx >= swipeThreshold ||
                                vx >= 420) {
                              _dragDx.value = 0.0;
                              widget.onSwiped(widget.rightPole);
                            } else {
                              _dragDx.value = 0.0;
                            }
                          },
                    child: Transform.translate(
                      offset: Offset(dx, 0),
                      child: Transform.rotate(
                        angle: angle,
                        child: RepaintBoundary(
                          child: Container(
                            width: double.infinity,
                            constraints: BoxConstraints(minHeight: 168.h),
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: widget.isDark
                                  ? AppColors.slate900
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: draggingLeft
                                    ? widget.primaryColor
                                    : (draggingRight
                                          ? AppColors.emerald500
                                          : widget.primaryColor.withValues(
                                              alpha: 0.35,
                                            )),
                                width: (draggingLeft || draggingRight)
                                    ? 2.2
                                    : 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: widget.isDark ? 0.3 : 0.07,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (draggingLeft || draggingRight) ...[
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          (draggingLeft
                                                  ? widget.primaryColor
                                                  : AppColors.emerald500)
                                              .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Text(
                                      draggingLeft
                                          ? widget.leftPole
                                          : widget.rightPole,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w800,
                                        color: draggingLeft
                                            ? widget.primaryColor
                                            : AppColors.emerald500,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 10.h),
                                ],
                                Text.rich(
                                  TextSpan(children: _buildSentenceSpans()),
                                  textAlign: TextAlign.center,
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .animate(key: ValueKey(widget.cardKeyId))
                  .fadeIn(duration: reduceMotion ? 0.ms : 180.ms);
            },
          ),
        ],
      ),
    );
  }

  List<InlineSpan> _buildSentenceSpans() {
    final text = widget.sentence;
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 18.sp,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: widget.isDark ? Colors.white : AppColors.slate900,
    );

    if (!widget.hintUsed || widget.evidenceWords.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final lower = text.toLowerCase();
    for (final ev in widget.evidenceWords) {
      if (ev.isEmpty) continue;
      final idx = lower.indexOf(ev.toLowerCase());
      if (idx != -1) {
        final end = idx + ev.length;
        return [
          if (idx > 0) TextSpan(text: text.substring(0, idx), style: baseStyle),
          TextSpan(
            text: text.substring(idx, end),
            style: baseStyle.copyWith(
              color: AppColors.amber500,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
              decorationThickness: 2,
            ),
          ),
          if (end < text.length)
            TextSpan(text: text.substring(end), style: baseStyle),
        ];
      }
    }
    return [TextSpan(text: text, style: baseStyle)];
  }
}

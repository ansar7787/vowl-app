import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Tactile 2-card velocity swipe stack for Mastery.
///
/// Users drag/fling the active context card left toward [leftPole] or right
/// toward [rightPole], with live blank-slot preview, tilt physics, and stamps.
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
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (widget.hasNextCard)
            Positioned(
              left: 12.w,
              right: 12.w,
              bottom: -8.h,
              child: Container(
                height: 36.h,
                decoration: BoxDecoration(
                  color: widget.isDark
                      ? AppColors.slate800.withValues(alpha: 0.75)
                      : AppColors.slate200.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(
                    color: widget.primaryColor.withValues(alpha: 0.18),
                  ),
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
              final previewWord = draggingLeft
                  ? widget.leftPole
                  : (draggingRight ? widget.rightPole : null);
              final dragAccent = draggingLeft
                  ? widget.primaryColor
                  : AppColors.emerald500;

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
                            constraints: BoxConstraints(minHeight: 176.h),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 18.h,
                            ),
                            decoration: BoxDecoration(
                              color: widget.isDark
                                  ? AppColors.slate900
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: (draggingLeft || draggingRight)
                                    ? dragAccent
                                    : widget.primaryColor.withValues(
                                        alpha: 0.35,
                                      ),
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
                                if (previewWord != null) ...[
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: dragAccent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Text(
                                      previewWord,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w800,
                                        color: dragAccent,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 10.h),
                                ],
                                Row(
                                  children: [
                                    Icon(
                                      Icons.chevron_left_rounded,
                                      size: 20.r,
                                      color: draggingLeft
                                          ? widget.primaryColor
                                          : (widget.isDark
                                                ? AppColors.slate600
                                                : AppColors.slate300),
                                    ),
                                    Expanded(
                                      child: Text.rich(
                                        TextSpan(
                                          children: _buildSentenceSpans(
                                            previewWord: previewWord,
                                            slotAccent:
                                                (draggingLeft || draggingRight)
                                                ? dragAccent
                                                : widget.primaryColor,
                                          ),
                                        ),
                                        textAlign: TextAlign.center,
                                        softWrap: true,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20.r,
                                      color: draggingRight
                                          ? AppColors.emerald500
                                          : (widget.isDark
                                                ? AppColors.slate600
                                                : AppColors.slate300),
                                    ),
                                  ],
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

  List<InlineSpan> _buildSentenceSpans({
    required String? previewWord,
    required Color slotAccent,
  }) {
    final text = widget.sentence;
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 17.5.sp,
      height: 1.5,
      fontWeight: FontWeight.w600,
      color: widget.isDark ? Colors.white : AppColors.slate900,
    );

    final parts = text.split(RegExp(r'_+'));
    final spans = <InlineSpan>[];

    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.addAll(_highlightEvidenceInChunk(parts[i], baseStyle));
      }
      if (i < parts.length - 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: slotAccent.withValues(
                  alpha: previewWord != null ? 0.18 : 0.1,
                ),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: slotAccent.withValues(
                    alpha: previewWord != null ? 0.8 : 0.45,
                  ),
                ),
              ),
              child: Text(
                previewWord ?? '?',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w800,
                  color: slotAccent,
                ),
              ),
            ),
          ),
        );
      }
    }
    return spans;
  }

  List<InlineSpan> _highlightEvidenceInChunk(
    String chunk,
    TextStyle baseStyle,
  ) {
    if (!widget.hintUsed || widget.evidenceWords.isEmpty) {
      return [TextSpan(text: chunk, style: baseStyle)];
    }

    final lower = chunk.toLowerCase();
    for (final ev in widget.evidenceWords) {
      if (ev.isEmpty) continue;
      final idx = lower.indexOf(ev.toLowerCase());
      if (idx != -1) {
        final end = idx + ev.length;
        return [
          if (idx > 0)
            TextSpan(text: chunk.substring(0, idx), style: baseStyle),
          TextSpan(
            text: chunk.substring(idx, end),
            style: baseStyle.copyWith(
              color: AppColors.amber500,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
              decorationThickness: 2,
            ),
          ),
          if (end < chunk.length)
            TextSpan(text: chunk.substring(end), style: baseStyle),
        ];
      }
    }
    return [TextSpan(text: chunk, style: baseStyle)];
  }
}

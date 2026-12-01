import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_learn_item.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_translatable_area.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_card_header.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_margin_note_card.dart';

/// Interactive reading card where learners swipe or tap to highlight clue
/// phrases inside a real-world message, unlocking [LearnMarginNoteCard].
class LearnHighlighterCard extends StatefulWidget {
  final ContextCluesLearnItem item;
  final Set<int> paintedIndices;
  final bool isClueUnlocked;
  final String? nudgeMessage;
  final String? helperGlossMessage;
  final int shakeTick;
  final ValueChanged<int> onPaintToken;
  final VoidCallback onAssistReveal;

  const LearnHighlighterCard({
    super.key,
    required this.item,
    required this.paintedIndices,
    required this.isClueUnlocked,
    required this.nudgeMessage,
    this.helperGlossMessage,
    required this.shakeTick,
    required this.onPaintToken,
    required this.onAssistReveal,
  });

  @override
  State<LearnHighlighterCard> createState() => _LearnHighlighterCardState();
}

class _LearnHighlighterCardState extends State<LearnHighlighterCard> {
  final Map<int, GlobalKey> _tokenKeys = {};

  @override
  void didUpdateWidget(covariant LearnHighlighterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _tokenKeys.clear();
    }
  }

  GlobalKey _keyFor(int index) =>
      _tokenKeys.putIfAbsent(index, () => GlobalKey());

  void _hitTestGlobalPosition(Offset globalPos) {
    for (final entry in _tokenKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final topLeft = box.localToGlobal(Offset.zero);
      if ((topLeft & box.size).contains(globalPos)) {
        widget.onPaintToken(entry.key);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final surface = isDark ? AppColors.slate900 : Colors.white;
    final border = isDark ? AppColors.slate800 : AppColors.slate200;

    return ShakeableWrapper(
      shakeCount: widget.shakeTick,
      offset: 4.0,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: widget.isClueUnlocked
                ? AppColors.emerald500.withValues(alpha: 0.45)
                : border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ContextCluesTranslatableArea(
          textToTranslate: widget.item.contextSentence,
          primaryColor: AppColors.indigo500,
          buttonSize: 18,
          bannerMargin: EdgeInsets.only(top: 10.h),
          builder: (context, translateAction, translatedBanner) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LearnCardHeader(
                item: widget.item,
                translateAction: translateAction,
              ),
              SizedBox(height: 14.h),
              _buildPromptStrip(isDark),
              SizedBox(height: 12.h),
              _buildPassageArea(isDark, reduceMotion),
              ?translatedBanner,
              if (widget.helperGlossMessage != null &&
                  !widget.isClueUnlocked) ...[
                SizedBox(height: 10.h),
                LearnHelperGlossBanner(
                  message: widget.helperGlossMessage!,
                  isDark: isDark,
                ),
              ],
              if (widget.nudgeMessage != null && !widget.isClueUnlocked) ...[
                SizedBox(height: 10.h),
                Text(
                  widget.nudgeMessage!,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.amber400 : AppColors.amber600,
                    height: 1.4,
                  ),
                ),
              ],
              if (!widget.isClueUnlocked) ...[
                SizedBox(height: 12.h),
                Align(
                  alignment: Alignment.centerRight,
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 200),
                    onTap: widget.onAssistReveal,
                    child: Container(
                      constraints: BoxConstraints(minHeight: 44.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.indigo500.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColors.indigo500.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_fix_high_rounded,
                            size: 16.r,
                            color: AppColors.indigo500,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            'Show Clue',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.indigo500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (widget.isClueUnlocked) ...[
                SizedBox(height: 14.h),
                LearnMarginNoteCard(
                  item: widget.item,
                  isDark: isDark,
                  reduceMotion: reduceMotion,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromptStrip(bool isDark) {
    final totalClues = widget.item.tokens.where((t) => t.isClueWord).length;
    final requiredClues = totalClues <= 1
        ? totalClues
        : (totalClues >= 3 ? 2 : 1);
    final paintedClues = widget.paintedIndices
        .where(
          (idx) =>
              idx < widget.item.tokens.length &&
              widget.item.tokens[idx].isClueWord,
        )
        .length
        .clamp(0, requiredClues);
    final badgeColor = widget.isClueUnlocked
        ? AppColors.emerald500
        : AppColors.amber500;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2.h),
          child: Icon(
            widget.isClueUnlocked
                ? Icons.check_circle_rounded
                : Icons.brush_rounded,
            size: 18.r,
            color: badgeColor,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            widget.isClueUnlocked
                ? 'Nice! Here is what it means:'
                : 'Tap or swipe the clues around "${widget.item.word}".',
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.slate200 : AppColors.slate700,
              height: 1.4,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
          ),
          child: Text(
            widget.isClueUnlocked
                ? 'Unlocked'
                : '$paintedClues/$requiredClues clues',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? (widget.isClueUnlocked
                        ? AppColors.emerald400
                        : AppColors.amber400)
                  : (widget.isClueUnlocked
                        ? AppColors.emerald600
                        : AppColors.amber600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPassageArea(bool isDark, bool reduceMotion) {
    final bg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : AppColors.slate50;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) =>
          _hitTestGlobalPosition(details.globalPosition),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isDark ? AppColors.slate800 : AppColors.slate200,
          ),
        ),
        child: Wrap(
          spacing: 5.w,
          runSpacing: 8.h,
          children: widget.item.tokens.map((token) {
            final isPainted = widget.paintedIndices.contains(token.index);
            final hasHelperGloss =
                !token.isTargetWord &&
                !token.isClueWord &&
                widget.item.helperGlosses.containsKey(token.normalized);

            Color fill = Colors.transparent;
            Color textColor = isDark ? Colors.white : AppColors.slate900;
            BoxBorder? chipBorder;

            if (token.isTargetWord) {
              fill = AppColors.indigo500.withValues(alpha: 0.16);
              textColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
              chipBorder = Border.all(
                color: AppColors.indigo500.withValues(alpha: 0.5),
                width: 1.4,
              );
            } else if (isPainted) {
              fill = AppColors.amber400.withValues(alpha: isDark ? 0.28 : 0.35);
              textColor = isDark ? AppColors.amber200 : AppColors.amber900;
              chipBorder = Border.all(
                color: AppColors.amber500.withValues(alpha: 0.65),
              );
            }

            return Semantics(
              button: !token.isTargetWord,
              label: token.display,
              child: GestureDetector(
                key: _keyFor(token.index),
                onTap: token.isTargetWord
                    ? null
                    : () => widget.onPaintToken(token.index),
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(8.r),
                    border: chipBorder,
                  ),
                  child: Text(
                    token.display,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: token.isTargetWord || isPainted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: textColor,
                      height: 1.35,
                      decoration: hasHelperGloss && !widget.isClueUnlocked
                          ? TextDecoration.underline
                          : null,
                      decorationStyle: hasHelperGloss && !widget.isClueUnlocked
                          ? TextDecorationStyle.dotted
                          : null,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

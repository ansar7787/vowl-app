import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/learn_reality_panel.dart';

/// Interactive Before/After split-curtain card comparing opposing real-life scenes.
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

class _LearnSplitCurtainCardState extends State<LearnSplitCurtainCard> {
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showOpposite = widget.curtainFraction < 0.5;
    final left = widget.pair.leftSide;
    final right = widget.pair.rightSide;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isDark ? AppColors.slate800 : AppColors.slate200,
            ),
          ),
          child: Row(
            children: [
              Text(widget.pair.topicEmoji, style: TextStyle(fontSize: 20.sp)),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        Text(
                          context.tr(
                            'antonym_search_ui.learn_scene_label',
                            fallback: 'REAL-LIFE SCENE',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: AppColors.indigo500,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (widget.hasExploredOpposite
                                        ? AppColors.emerald500
                                        : AppColors.amber500)
                                    .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            widget.hasExploredOpposite
                                ? context.tr(
                                    'antonym_search_ui.learn_both_explored',
                                    fallback: 'BOTH SIDES EXPLORED ✓',
                                  )
                                : context.tr(
                                    'antonym_search_ui.learn_compare_prompt',
                                    fallback: 'COMPARE OPPOSITE →',
                                  ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: widget.hasExploredOpposite
                                  ? AppColors.emerald500
                                  : (isDark
                                        ? AppColors.amber200
                                        : AppColors.amber900),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      widget.pair.sceneContext,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: LearnPoleButton(
                label: left.word,
                isActive: !showOpposite,
                activeColor: AppColors.emerald500,
                isDark: isDark,
                onTap: () => widget.onSnapSide(false),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              child: Semantics(
                button: true,
                label: 'Flip between ${left.word} and ${right.word}',
                child: ScaleButton(
                  onTap: () => widget.onSnapSide(!showOpposite),
                  child: Container(
                    width: 40.r,
                    height: 40.r,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate900 : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColors.slate700 : AppColors.slate300,
                      ),
                    ),
                    child: Icon(
                      Icons.compare_arrows_rounded,
                      size: 20.r,
                      color: AppColors.indigo500,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: LearnPoleButton(
                label: right.word,
                isActive: showOpposite,
                activeColor: AppColors.rose500,
                isDark: isDark,
                onTap: () => widget.onSnapSide(true),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            final dividerX = (widget.curtainFraction * cardWidth).clamp(
              14.0,
              cardWidth - 14.0,
            );

            return Semantics(
              label:
                  'Split comparison card between ${left.word} and ${right.word}. Drag horizontally or tap word buttons above to switch.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _isDragging = true,
                onHorizontalDragUpdate: (details) {
                  if (cardWidth <= 0) return;
                  final next =
                      widget.curtainFraction + (details.delta.dx / cardWidth);
                  widget.onDragUpdateFraction(next);
                },
                onHorizontalDragEnd: (_) {
                  _isDragging = false;
                  widget.onDragEnd();
                },
                onHorizontalDragCancel: () {
                  _isDragging = false;
                  widget.onDragEnd();
                },
                child: RepaintBoundary(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Stack(
                      children: [
                        IgnorePointer(
                          ignoring: !showOpposite,
                          child: LearnRealityPanel(
                            side: right,
                            badgeText: context.tr(
                              'antonym_search_ui.learn_opposite_badge',
                              fallback: 'OPPOSITE REALITY',
                            ),
                            accent: AppColors.rose500,
                            isDark: isDark,
                            onSpeakWord: () => widget.onSpeak(right.word),
                            onSpeakSentence: () =>
                                widget.onSpeak(right.sentence),
                          ),
                        ),
                        IgnorePointer(
                          ignoring: showOpposite,
                          child: AnimatedOpacity(
                            duration: _isDragging
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            opacity: widget.curtainFraction <= 0.02 ? 0.0 : 1.0,
                            child: ClipRect(
                              clipper: _HorizontalCurtainClipper(
                                widget.curtainFraction,
                              ),
                              child: LearnRealityPanel(
                                side: left,
                                badgeText: context.tr(
                                  'antonym_search_ui.learn_base_badge',
                                  fallback: 'BASE WORD',
                                ),
                                accent: AppColors.emerald500,
                                isDark: isDark,
                                onSpeakWord: () => widget.onSpeak(left.word),
                                onSpeakSentence: () =>
                                    widget.onSpeak(left.sentence),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: dividerX - 24.w,
                          top: 0,
                          bottom: 0,
                          width: 48.w,
                          child: IgnorePointer(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 3.w,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                                Container(
                                  width: 38.r,
                                  height: 38.r,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: showOpposite
                                        ? AppColors.rose500
                                        : AppColors.emerald500,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.25,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.drag_indicator_rounded,
                                    color: Colors.white,
                                    size: 18.r,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        SizedBox(height: 8.h),
        Text(
          context.tr(
            'antonym_search_ui.learn_drag_hint',
            fallback:
                'Drag the curtain across or tap a word above to reverse the scene',
          ),
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w500,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
          ),
        ),
      ],
    );
  }
}

class _HorizontalCurtainClipper extends CustomClipper<Rect> {
  final double fraction;
  const _HorizontalCurtainClipper(this.fraction);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    0,
    0,
    (size.width * fraction).clamp(0.0, size.width),
    size.height,
  );

  @override
  bool shouldReclip(covariant _HorizontalCurtainClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

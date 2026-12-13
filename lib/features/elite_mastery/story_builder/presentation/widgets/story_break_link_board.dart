import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_break_feedback_cards.dart';
import 'story_translate_bar.dart';

/// Interactive story strip for the Learn Phase ("Break & Link Lab").
class StoryBreakLinkBoard extends StatelessWidget {
  final LearnStoryItem item;
  final List<int> order;
  final int? activeLinkIndex;
  final Set<int> exploredLinks;
  final String? swapWarning;
  final int shakeCount;
  final ValueChanged<int> onLinkTap;
  final ValueChanged<int> onSwapTap;
  final VoidCallback onRestoreOrder;

  const StoryBreakLinkBoard({
    super.key,
    required this.item,
    required this.order,
    required this.activeLinkIndex,
    required this.exploredLinks,
    required this.swapWarning,
    required this.shakeCount,
    required this.onLinkTap,
    required this.onSwapTap,
    required this.onRestoreOrder,
  });

  @override
  Widget build(BuildContext context) {
    final isNatural = StoryBuilderController.isNaturalOrder(order);
    final activeLink =
        (isNatural &&
            activeLinkIndex != null &&
            activeLinkIndex! >= 0 &&
            activeLinkIndex! < item.links.length)
        ? item.links[activeLinkIndex!]
        : null;

    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4.0,
      duration: const Duration(milliseconds: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (swapWarning != null) ...[
            StoryBreakWarningBanner(
              warning: swapWarning!,
              onRestore: onRestoreOrder,
            ),
            SizedBox(height: 12.h),
          ],
          for (var pos = 0; pos < order.length; pos++) ...[
            _StoryLineCard(
              position: pos,
              sentence: item.lines[order[pos]],
              isOutOfPlace: order[pos] != pos,
              highlightPhrase: _highlightForPosition(
                pos: pos,
                isNatural: isNatural,
                activeLink: activeLink,
              ),
            ),
            if (pos < order.length - 1) ...[
              _BridgeRow(
                boundaryIndex: pos,
                link: pos < item.links.length ? item.links[pos] : null,
                isNatural: isNatural,
                isSelected: isNatural && activeLinkIndex == pos,
                isExplored: exploredLinks.contains(pos),
                onLinkTap: () => onLinkTap(pos),
                onSwapTap: () => onSwapTap(pos),
              ),
              if (isNatural &&
                  activeLinkIndex == pos &&
                  activeLink != null) ...[
                StoryLinkWhyCard(link: activeLink),
                SizedBox(height: 8.h),
              ],
            ],
          ],
        ],
      ),
    );
  }

  String? _highlightForPosition({
    required int pos,
    required bool isNatural,
    required LearnStoryLink? activeLink,
  }) {
    if (!isNatural || activeLink == null || activeLinkIndex == null) {
      return null;
    }
    if (pos == activeLinkIndex) return activeLink.fromPhrase;
    if (pos == activeLinkIndex! + 1) return activeLink.toPhrase;
    return null;
  }
}

class _StoryLineCard extends StatelessWidget {
  final int position;
  final String sentence;
  final bool isOutOfPlace;
  final String? highlightPhrase;

  const _StoryLineCard({
    required this.position,
    required this.sentence,
    required this.isOutOfPlace,
    required this.highlightPhrase,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final accent = isOutOfPlace ? AppColors.rose500 : AppColors.indigo500;
    final span = StoryBuilderController.splitHighlightSpan(
      sentence,
      highlightPhrase,
    );

    return Container(
      key: Key('learn_line_card_$position'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: isOutOfPlace
            ? AppColors.rose500.withValues(alpha: dark ? 0.14 : 0.08)
            : (dark ? AppColors.slate900 : Colors.white),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: highlightPhrase != null
              ? AppColors.indigo500
              : (isOutOfPlace
                    ? AppColors.rose500
                    : (dark ? AppColors.slate700 : AppColors.slate200)),
          width: (highlightPhrase != null || isOutOfPlace) ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26.r,
                height: 26.r,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${position + 1}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: ElitePhaseHelper.accentInk(
                      context,
                      isOutOfPlace ? AppColors.rose500 : AppColors.indigo400,
                      isOutOfPlace ? AppColors.rose700 : AppColors.indigo600,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      height: 1.45,
                      color: primaryInk,
                      fontWeight: FontWeight.w400,
                    ),
                    children: [
                      TextSpan(text: span.before),
                      if (span.match.isNotEmpty)
                        TextSpan(
                          text: span.match,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ElitePhaseHelper.accentInk(
                              context,
                              AppColors.indigo400,
                              AppColors.indigo600,
                            ),
                            backgroundColor: AppColors.indigo500.withValues(
                              alpha: dark ? 0.2 : 0.1,
                            ),
                          ),
                        ),
                      TextSpan(text: span.after),
                    ],
                  ),
                ),
              ),
            ],
          ),
          StoryTranslateBar(
            text: sentence,
            margin: EdgeInsets.only(top: 4.h, left: 36.w),
          ),
        ],
      ),
    );
  }
}

class _BridgeRow extends StatelessWidget {
  final int boundaryIndex;
  final LearnStoryLink? link;
  final bool isNatural;
  final bool isSelected;
  final bool isExplored;
  final VoidCallback onLinkTap;
  final VoidCallback onSwapTap;

  const _BridgeRow({
    required this.boundaryIndex,
    required this.link,
    required this.isNatural,
    required this.isSelected,
    required this.isExplored,
    required this.onLinkTap,
    required this.onSwapTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final label = link?.ruleTag ?? 'Story Link';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          if (isNatural && link != null)
            Expanded(
              child: ScaleButton(
                key: Key('learn_link_button_$boundaryIndex'),
                debounceDuration: const Duration(milliseconds: 120),
                onTap: onLinkTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.indigo500.withValues(
                              alpha: dark ? 0.26 : 0.14,
                            )
                          : (isExplored
                                ? AppColors.emerald500.withValues(
                                    alpha: dark ? 0.14 : 0.08,
                                  )
                                : (dark
                                      ? AppColors.slate800
                                      : AppColors.slate100)),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.indigo500
                            : (isExplored
                                  ? AppColors.emerald500.withValues(alpha: 0.4)
                                  : (dark
                                        ? AppColors.slate700
                                        : AppColors.slate200)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isExplored
                              ? Icons.check_circle_rounded
                              : Icons.link_rounded,
                          size: 16.r,
                          color: ElitePhaseHelper.accentInk(
                            context,
                            isExplored
                                ? AppColors.emerald400
                                : AppColors.indigo400,
                            isExplored
                                ? AppColors.emerald600
                                : AppColors.indigo600,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: ElitePhaseHelper.primaryInk(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Text(
                  'Swap again or tap Restore Order',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    color: ElitePhaseHelper.mutedInk(context),
                  ),
                ),
              ),
            ),
          SizedBox(width: 8.w),
          ScaleButton(
            key: Key('learn_swap_button_$boundaryIndex'),
            debounceDuration: const Duration(milliseconds: 120),
            onTap: onSwapTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: dark ? AppColors.slate800 : AppColors.slate100,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: dark ? AppColors.slate700 : AppColors.slate300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swap_vert_rounded,
                      size: 16.r,
                      color: ElitePhaseHelper.secondaryInk(context),
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      'Swap',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: ElitePhaseHelper.primaryInk(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

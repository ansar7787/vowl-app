import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_break_feedback_cards.dart';
import 'story_learn_line_card.dart';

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
            StoryLearnLineCard(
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
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.indigo600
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
                              ? AppColors.indigo600
                              : (isExplored
                                    ? AppColors.emerald500.withValues(
                                        alpha: 0.4,
                                      )
                                    : (dark
                                          ? AppColors.slate700
                                          : AppColors.slate200)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isExplored
                                ? Icons.check_circle_rounded
                                : Icons.link_rounded,
                            size: 16.r,
                            color: isSelected
                                ? Colors.white
                                : ElitePhaseHelper.accentInk(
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
                                color: isSelected
                                    ? Colors.white
                                    : ElitePhaseHelper.primaryInk(context),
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Text(
                      'Swap again or tap Restore Order',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        color: ElitePhaseHelper.mutedInk(context),
                      ),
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
                constraints: const BoxConstraints(minWidth: 82, minHeight: 48),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  alignment: Alignment.center,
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
                          fontSize: 12.5.sp,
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
      ),
    );
  }
}

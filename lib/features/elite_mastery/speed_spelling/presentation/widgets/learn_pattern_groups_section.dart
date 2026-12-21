import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';

/// Tappable grapheme-to-sound chips and translatable phonics rule note
/// for [LearnPatternSpotlight].
class LearnPatternGroupsSection extends StatelessWidget {
  final SpeedSpellingLearnItem item;
  final int? activeGroupIndex;
  final ValueChanged<int> onSelectGroup;

  const LearnPatternGroupsSection({
    super.key,
    required this.item,
    required this.activeGroupIndex,
    required this.onSelectGroup,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final categoryInk = ElitePhaseHelper.accentInk(
      context,
      CategoryColors.accessibleAccent(
        CategoryColors.eliteMastery,
        isDark: true,
      ),
      CategoryColors.eliteMasteryDark,
    );
    final activeGroup =
        (activeGroupIndex != null &&
            activeGroupIndex! >= 0 &&
            activeGroupIndex! < item.patternGroups.length)
        ? item.patternGroups[activeGroupIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 14.h),
        Text(
          'Tap a part to see why it is spelled this way:',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: mutedInk,
          ),
        ),
        SizedBox(height: 10.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: List.generate(item.patternGroups.length, (i) {
            final group = item.patternGroups[i];
            final isSelected = activeGroupIndex == i;
            final isFocus = group.highlight;
            final borderColor = isSelected
                ? CategoryColors.eliteMastery
                : (isFocus
                      ? CategoryColors.eliteMastery.withValues(alpha: 0.55)
                      : (dark ? AppColors.slate700 : AppColors.slate300));
            final bgColor = isSelected
                ? CategoryColors.eliteMastery.withValues(
                    alpha: dark ? 0.24 : 0.14,
                  )
                : (isFocus
                      ? CategoryColors.eliteMastery.withValues(alpha: 0.08)
                      : (dark ? AppColors.slate800 : Colors.white));

            return Semantics(
              button: true,
              selected: isSelected,
              label: 'Sound group ${group.letters}, sound ${group.sound}',
              child: ScaleButton(
                key: Key('learn_pattern_group_$i'),
                onTap: () => onSelectGroup(i),
                child: AnimatedContainer(
                  duration: VowlMotion.shouldReduceMotion(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(
                    minWidth: 52,
                    minHeight: 48,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: borderColor,
                      width: isSelected ? 2 : 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        group.letters,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: isFocus ? categoryInk : primaryInk,
                        ),
                      ),
                      Text(
                        group.sound,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w500,
                          color: mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        if (activeGroup != null && activeGroup.note.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            key: const Key('learn_group_note'),
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: dark ? AppColors.slate800 : AppColors.slate100,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: dark ? AppColors.slate700 : AppColors.slate200,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.hearing_rounded,
                      size: 16.sp,
                      color: categoryInk,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        activeGroup.sound.isNotEmpty
                            ? '${activeGroup.letters} (${activeGroup.sound}): ${activeGroup.note}'
                            : '${activeGroup.letters}: ${activeGroup.note}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          color: primaryInk,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                EliteTranslateBar(
                  key: ValueKey('rule_${item.id}_${activeGroupIndex ?? -1}'),
                  buttonKey: const Key('learn_rule_translate_button'),
                  originalText: activeGroup.note,
                  accentColor: categoryInk,
                  label: 'Translate rule',
                  minTouchTarget: 48,
                  stopAudioOnToggle: true,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_stitch_rows.dart';

/// Live growing story paragraph canvas for Mastery Story Builder.
///
/// Sentences flow together as one readable story as the player taps cards from
/// the deck below. Tapping any stitched sentence chip pops it (and subsequent
/// chips) back into the deck, and wrong retries highlight the broken seam.
class StoryStitchCanvas extends StatelessWidget {
  final List<String> sentences;
  final List<int> stitchedIndices;
  final List<String> roles;
  final List<String> linkCues;
  final String? sequenceLogic;
  final bool showRoleHints;
  final int? brokenSeamIndex;
  final bool isLocked;
  final bool isHintLockedSlot0;
  final ThemeResult theme;
  final ValueChanged<int> onPopFromPosition;
  final VoidCallback onListenStory;

  const StoryStitchCanvas({
    super.key,
    required this.sentences,
    required this.stitchedIndices,
    required this.roles,
    this.linkCues = const [],
    this.sequenceLogic,
    this.showRoleHints = true,
    required this.brokenSeamIndex,
    required this.isLocked,
    required this.isHintLockedSlot0,
    required this.theme,
    required this.onPopFromPosition,
    required this.onListenStory,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final total = sentences.length;

    return Container(
      key: const Key('mastery_stitch_canvas'),
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isLocked
            ? AppColors.emerald500.withValues(alpha: dark ? 0.14 : 0.08)
            : (dark ? AppColors.slate900 : Colors.white),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isLocked
              ? AppColors.emerald500
              : theme.primaryColor.withValues(alpha: dark ? 0.45 : 0.3),
          width: isLocked ? 1.5 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isLocked ? Icons.verified_rounded : Icons.edit_note_rounded,
                size: 18.r,
                color: isLocked ? emeraldInk : theme.primaryColor,
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  isLocked
                      ? 'Ready to Read Aloud'
                      : 'Your Story (${stitchedIndices.length} of $total)',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: isLocked ? emeraldInk : theme.primaryColor,
                  ),
                ),
              ),
              if (isLocked)
                ScaleButton(
                  key: const Key('mastery_listen_story_button'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: onListenStory,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.slate800 : Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: AppColors.emerald500.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 16.r,
                            color: emeraldInk,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Hear Story',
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
          SizedBox(height: 10.h),
          if (brokenSeamIndex != null &&
              brokenSeamIndex! >= 0 &&
              !isLocked) ...[
            StorySeamBreakCallout(seamIndex: brokenSeamIndex!),
            SizedBox(height: 10.h),
          ],
          if (stitchedIndices.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 18.h),
              decoration: BoxDecoration(
                color: ElitePhaseHelper.subCardColor(context),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: ElitePhaseHelper.subCardBorderColor(context),
                ),
              ),
              child: Text(
                showRoleHints
                    ? 'Tap the story cards below in order (${roles.join(' ➔ ')}) to build your paragraph here.'
                    : 'Tap the story cards below in natural order to build your paragraph here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  height: 1.4,
                  color: ElitePhaseHelper.mutedInk(context),
                ),
              ),
            )
          else if (isLocked)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (linkCues.isNotEmpty) ...[
                  Text(
                    'Focus on these key phrases as you read aloud:',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: emeraldInk,
                    ),
                  ),
                  SizedBox(height: 6.h),
                ],
                Text.rich(
                  key: const Key('mastery_locked_paragraph'),
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5.sp,
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                      color: ElitePhaseHelper.primaryInk(context),
                    ),
                    children: [
                      for (final span
                          in StoryBuilderController.splitMultiHighlightSpans(
                            StoryBuilderController.buildStitchedParagraph(
                              stitchedIndices,
                              sentences,
                            ),
                            linkCues,
                          ))
                        TextSpan(
                          text: span.text,
                          style: span.isHighlight
                              ? TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: emeraldInk,
                                  backgroundColor: AppColors.emerald500
                                      .withValues(alpha: dark ? 0.2 : 0.12),
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
                if (linkCues.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      for (var i = 0; i < linkCues.length; i++)
                        ScaleButton(
                          key: Key('mastery_focus_chip_$i'),
                          debounceDuration: const Duration(milliseconds: 120),
                          onTap: () => ElitePhaseHelper.playAudio(
                            linkCues[i],
                            speed: 0.38,
                          ),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9.w,
                              vertical: 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: dark ? AppColors.slate800 : Colors.white,
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(
                                color: AppColors.emerald500.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.volume_up_rounded,
                                  size: 14.r,
                                  color: emeraldInk,
                                ),
                                SizedBox(width: 4.w),
                                Flexible(
                                  child: Text(
                                    linkCues[i],
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      color: ElitePhaseHelper.primaryInk(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (sequenceLogic != null &&
                    sequenceLogic!.trim().isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  Text(
                    'Flow pattern: ${sequenceLogic!.trim()}',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: ElitePhaseHelper.secondaryInk(context),
                    ),
                  ),
                ],
              ],
            ).animate().fadeIn(duration: 200.ms)
          else ...[
            for (var pos = 0; pos < stitchedIndices.length; pos++) ...[
              StoryStitchedSentenceRow(
                position: pos,
                roleLabel: showRoleHints && pos < roles.length
                    ? roles[pos]
                    : 'Step ${pos + 1}',
                sentence: sentences[stitchedIndices[pos]],
                isHintLocked: isHintLockedSlot0 && pos == 0,
                isBrokenSeam: brokenSeamIndex == pos,
                theme: theme,
                onTapUndo: (isHintLockedSlot0 && pos == 0)
                    ? null
                    : () => onPopFromPosition(pos),
              ),
              if (pos < stitchedIndices.length - 1) SizedBox(height: 6.h),
            ],
          ],
        ],
      ),
    );
  }
}

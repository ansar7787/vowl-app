import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';

/// Live growing story paragraph canvas for Mastery Story Builder.
///
/// Sentences flow together as one readable story as the player taps cards from
/// the deck below. Tapping any stitched sentence chip pops it (and subsequent
/// chips) back into the deck, and wrong retries highlight the broken seam.
class StoryStitchCanvas extends StatelessWidget {
  final List<String> sentences;
  final List<int> stitchedIndices;
  final List<String> roles;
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
                      ? 'STORY LOCKED • READY TO SPEAK'
                      : 'YOUR STORY (${stitchedIndices.length}/$total)',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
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
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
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
            _SeamBreakCallout(seamIndex: brokenSeamIndex!),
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
                'Tap the story cards below in order (${roles.join(' ➔ ')}) to build your paragraph here.',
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
            Text(
              StoryBuilderController.buildStitchedParagraph(
                stitchedIndices,
                sentences,
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15.sp,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: ElitePhaseHelper.primaryInk(context),
              ),
            ).animate().fadeIn(duration: 200.ms)
          else ...[
            for (var pos = 0; pos < stitchedIndices.length; pos++) ...[
              _StitchedSentenceRow(
                position: pos,
                roleLabel: pos < roles.length ? roles[pos] : 'Step ${pos + 1}',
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

class _SeamBreakCallout extends StatelessWidget {
  final int seamIndex;

  const _SeamBreakCallout({required this.seamIndex});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('mastery_seam_break_callout'),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.rose500.withValues(alpha: dark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: AppColors.rose500.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.bolt_rounded,
              size: 16.r,
              color: ElitePhaseHelper.accentInk(
                context,
                AppColors.rose500,
                AppColors.rose700,
              ),
            ),
            SizedBox(width: 6.w),
            Expanded(
              child: Text(
                'Flow broke at step ${seamIndex + 1}. Tap a sentence above to rewind and swap!',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: ElitePhaseHelper.primaryInk(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StitchedSentenceRow extends StatelessWidget {
  final int position;
  final String roleLabel;
  final String sentence;
  final bool isHintLocked;
  final bool isBrokenSeam;
  final ThemeResult theme;
  final VoidCallback? onTapUndo;

  const _StitchedSentenceRow({
    required this.position,
    required this.roleLabel,
    required this.sentence,
    required this.isHintLocked,
    required this.isBrokenSeam,
    required this.theme,
    required this.onTapUndo,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final rowContent = Container(
      key: Key('mastery_stitched_row_$position'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: isBrokenSeam
            ? AppColors.rose500.withValues(alpha: dark ? 0.16 : 0.08)
            : (isHintLocked
                  ? AppColors.emerald500.withValues(alpha: dark ? 0.14 : 0.08)
                  : ElitePhaseHelper.subCardColor(context)),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isBrokenSeam
              ? AppColors.rose500
              : (isHintLocked
                    ? AppColors.emerald500.withValues(alpha: 0.55)
                    : ElitePhaseHelper.subCardBorderColor(context)),
          width: isBrokenSeam ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: (isBrokenSeam ? AppColors.rose500 : theme.primaryColor)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              roleLabel,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.sp,
                fontWeight: FontWeight.w800,
                color: isBrokenSeam
                    ? roseInk
                    : ElitePhaseHelper.accentInk(
                        context,
                        AppColors.indigo400,
                        AppColors.indigo600,
                      ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              sentence,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: ElitePhaseHelper.primaryInk(context),
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Icon(
            isHintLocked
                ? Icons.lock_rounded
                : (isBrokenSeam ? Icons.bolt_rounded : Icons.close_rounded),
            size: 16.r,
            color: isHintLocked
                ? ElitePhaseHelper.accentInk(
                    context,
                    AppColors.emerald400,
                    AppColors.emerald600,
                  )
                : (isBrokenSeam ? roseInk : ElitePhaseHelper.mutedInk(context)),
          ),
        ],
      ),
    );

    if (onTapUndo == null) return rowContent;
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTapUndo,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: rowContent,
      ),
    ).animate().fadeIn(duration: 160.ms).slideY(begin: 0.06, end: 0);
  }
}

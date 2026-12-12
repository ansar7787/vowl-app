import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/phases/phase_translate_bar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/widgets/tts_speak_icon.dart';

/// Interactive sound-to-letter discovery card for the Learn phase.
///
/// Splits the target word into tappable phonetic-grapheme blocks so learners
/// inspect tricky patterns alongside 1.0x / 0.7x audio playback.
class LearnPatternSpotlight extends StatelessWidget {
  final SpeedSpellingLearnItem item;
  final int? activeGroupIndex;
  final bool isShutterClosed;
  final bool isSlowAudio;
  final ValueChanged<int> onSelectGroup;
  final VoidCallback onPlayAudio;
  final VoidCallback onToggleSpeed;

  const LearnPatternSpotlight({
    super.key,
    required this.item,
    required this.activeGroupIndex,
    required this.isShutterClosed,
    required this.isSlowAudio,
    required this.onSelectGroup,
    required this.onPlayAudio,
    required this.onToggleSpeed,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final mutedInk = ElitePhaseHelper.mutedInk(context);
    final indigoInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    final amberInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.amber400,
      AppColors.amber600,
    );
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald500,
      AppColors.emerald600,
    );

    final activeGroup =
        (activeGroupIndex != null &&
            activeGroupIndex! >= 0 &&
            activeGroupIndex! < item.patternGroups.length)
        ? item.patternGroups[activeGroupIndex!]
        : null;

    Widget buildHighlightedWord() {
      if (isShutterClosed) {
        return Text(
          'Word hidden — tap a sound or open shutter',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
            color: mutedInk,
            letterSpacing: 0.2,
          ),
        );
      }
      final joined = item.patternGroups.map((g) => g.letters).join();
      final wordStyle = TextStyle(
        fontFamily: 'Outfit',
        fontSize: 28.sp,
        fontWeight: FontWeight.w800,
        color: primaryInk,
        letterSpacing: 1.2,
      );
      if (joined != item.word || activeGroupIndex == null) {
        return Text(item.word, style: wordStyle);
      }
      return Text.rich(
        TextSpan(
          style: wordStyle,
          children: [
            for (var i = 0; i < item.patternGroups.length; i++)
              TextSpan(
                text: item.patternGroups[i].letters,
                style: activeGroupIndex == i
                    ? TextStyle(
                        color: item.patternGroups[i].highlight
                            ? amberInk
                            : indigoInk,
                        decoration: TextDecoration.underline,
                      )
                    : null,
              ),
          ],
        ),
        key: const Key('learn_highlighted_word'),
      );
    }

    final metaParts = <String>[
      if (item.ipa.isNotEmpty) item.ipa,
      if (item.partOfSpeech.isNotEmpty) item.partOfSpeech,
      if (!isShutterClosed && item.syllables.length > 1)
        item.syllables.join(' · '),
    ];

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: ElitePhaseHelper.heroCardDecoration(
        context,
        accentColor: AppColors.indigo500,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _badgeChip(
                'CEFR ${item.cefr}',
                AppColors.indigo500.withValues(alpha: 0.14),
                indigoInk,
              ),
              _badgeChip(
                item.spellingRule,
                AppColors.amber400.withValues(alpha: 0.16),
                amberInk,
                icon: Icons.auto_awesome_rounded,
              ),
              _badgeChip(
                item.difficultyTier,
                AppColors.emerald500.withValues(alpha: 0.14),
                emeraldInk,
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildHighlightedWord(),
                    if (metaParts.isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        metaParts.join(' · '),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: indigoInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: isSlowAudio
                    ? 'Slow speed active'
                    : 'Normal speed active',
                child: ScaleButton(
                  key: const Key('learn_speed_toggle'),
                  onTap: onToggleSpeed,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 10.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSlowAudio
                          ? AppColors.amber500.withValues(alpha: 0.18)
                          : (dark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isSlowAudio
                            ? AppColors.amber500
                            : (dark ? AppColors.slate700 : AppColors.slate300),
                      ),
                    ),
                    child: Text(
                      isSlowAudio ? '0.7x' : '1.0x',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isSlowAudio ? amberInk : primaryInk,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Semantics(
                button: true,
                label: 'Listen to word pronunciation',
                child: ScaleButton(
                  key: const Key('learn_audio_button'),
                  onTap: onPlayAudio,
                  child: Container(
                    width: math.max(48.0, 48.r),
                    height: math.max(48.0, 48.r),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: SpeedSpellingSpeakIcon(
                      color: Colors.white,
                      size: 22.r,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!isShutterClosed) ...[
            SizedBox(height: 14.h),
            Text(
              'Tap each sound block to inspect why it is spelled this way:',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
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
                    ? AppColors.indigo500
                    : (isFocus
                          ? AppColors.amber500.withValues(alpha: 0.7)
                          : (dark ? AppColors.slate700 : AppColors.slate300));
                final bgColor = isSelected
                    ? AppColors.indigo500.withValues(alpha: dark ? 0.28 : 0.14)
                    : (isFocus
                          ? AppColors.amber400.withValues(
                              alpha: dark ? 0.14 : 0.12,
                            )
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
                              fontWeight: FontWeight.w800,
                              color: isFocus ? amberInk : primaryInk,
                            ),
                          ),
                          Text(
                            group.sound,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.hearing_rounded, size: 16.sp, color: indigoInk),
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
              ),
            ],
          ],
          SizedBox(height: 8.h),
          PhaseTranslateBar(originalText: item.word, accentColor: indigoInk),
        ],
      ),
    );
  }

  Widget _badgeChip(
    String label,
    Color bgColor,
    Color textColor, {
    IconData? icon,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.sp, color: textColor),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

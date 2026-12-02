import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/learn_timeline_track.dart';

/// Interactive 3-beat Action Timeline (`Before -> Verb+Particle -> Result`)
/// with a live Particle Scrub Strip and TTS playback trigger.
class LearnActionTimeline extends StatelessWidget {
  final PhrasalLearnItem item;
  final int selectedIndex;
  final Color primaryColor;
  final ValueChanged<int> onSelectParticle;
  final ValueChanged<String> onSpeak;

  const LearnActionTimeline({
    super.key,
    required this.item,
    required this.selectedIndex,
    required this.primaryColor,
    required this.onSelectParticle,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeIdx = selectedIndex.clamp(0, item.timelineParticles.length - 1);
    final active = item.timelineParticles[safeIdx];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: isDark ? 0.12 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top level + grammar pills
          Wrap(
            spacing: 6.w,
            runSpacing: 4.h,
            children: [
              _buildPill(item.cefr, primaryColor, isDark),
              _buildPill(
                item.separable ? 'Can split' : 'Keep together',
                item.separable ? AppColors.emerald500 : AppColors.indigo500,
                isDark,
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Top header: Emoji + Target Word + Formal Equivalent + TTS Speak
          Row(
            children: [
              Text(item.topicEmoji, style: TextStyle(fontSize: 24.sp)),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStressedPhrase(
                      phrase: active.phrase,
                      verb: item.verb,
                      particle: active.particle,
                      primaryColor: primaryColor,
                      isDark: isDark,
                    ),
                    Text(
                      '${item.pronunciationTip}  •  ≈ ${item.formalEquivalent}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: () => onSpeak(active.textToSpeak),
                child: Semantics(
                  label: 'Listen to ${active.phrase}',
                  button: true,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: 48.w,
                      minHeight: 48.h,
                    ),
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: primaryColor,
                      size: 22.r,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          // Particle Scrub Strip
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: List.generate(item.timelineParticles.length, (idx) {
              final option = item.timelineParticles[idx];
              final isSelected = idx == safeIdx;
              final badgeColor = option.isTarget
                  ? primaryColor
                  : AppColors.slate500;
              return ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: () => onSelectParticle(idx),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? badgeColor
                        : badgeColor.withValues(alpha: isDark ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isSelected
                          ? badgeColor
                          : badgeColor.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          '${item.verb} + ${option.particle}',
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : (isDark
                                      ? AppColors.slate200
                                      : AppColors.slate800),
                          ),
                        ),
                      ),
                      if (option.isTarget) ...[
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.star_rounded,
                          size: 14.r,
                          color: isSelected ? Colors.white : AppColors.amber500,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),

          SizedBox(height: 16.h),

          // 3-Beat Visual Action Timeline
          LearnTimelineTrack(
            itemId: item.id,
            active: active,
            primaryColor: primaryColor,
            isDark: isDark,
            onSpeak: onSpeak,
          ),
        ],
      ),
    );
  }

  Widget _buildStressedPhrase({
    required String phrase,
    required String verb,
    required String particle,
    required Color primaryColor,
    required bool isDark,
  }) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 19.sp,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : AppColors.slate900,
    );
    final upper = phrase.toUpperCase();
    final pUpper = particle.toUpperCase();
    final idx = pUpper.isNotEmpty ? upper.lastIndexOf(pUpper) : -1;
    if (idx <= 0 || verb.isEmpty) {
      return Text(phrase, softWrap: true, style: baseStyle);
    }
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: phrase.substring(0, idx)),
          TextSpan(
            text: phrase.substring(idx),
            style: baseStyle.copyWith(
              color: primaryColor,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: primaryColor.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
      softWrap: true,
    );
  }

  Widget _buildPill(String label, Color color, bool isDark) => Container(
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? 0.2 : 0.12),
      borderRadius: BorderRadius.circular(8.r),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';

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
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.4,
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
                item.separable ? 'Separable' : 'Inseparable',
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
                    Text(
                      active.phrase,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                    Text(
                      '${item.pronunciationTip}  •  ≈ ${item.formalEquivalent}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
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
                      borderRadius: BorderRadius.circular(14.r),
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
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: isSelected
                          ? badgeColor
                          : badgeColor.withValues(alpha: 0.35),
                      width: 1.4,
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
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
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
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: Container(
              key: ValueKey('${item.id}_${active.particle}'),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.slate800.withValues(alpha: 0.7)
                    : AppColors.slate50,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: isDark ? AppColors.slate700 : AppColors.slate200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildNode(
                          active.beforeEmoji,
                          active.beforeLabel,
                          isDark,
                        ),
                      ),
                      _buildArrow(),
                      Flexible(
                        flex: 2,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: active.isTarget
                                ? primaryColor.withValues(alpha: 0.16)
                                : AppColors.slate500.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: active.isTarget
                                  ? primaryColor
                                  : AppColors.slate400,
                            ),
                          ),
                          child: Text(
                            active.phrase,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              color: active.isTarget
                                  ? primaryColor
                                  : (isDark
                                        ? AppColors.slate200
                                        : AppColors.slate700),
                            ),
                          ),
                        ),
                      ),
                      _buildArrow(),
                      Expanded(
                        child: _buildNode(
                          active.afterEmoji,
                          active.afterLabel,
                          isDark,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    active.meaning,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ScaleButton(
                    debounceDuration: const Duration(milliseconds: 180),
                    onTap: () => onSpeak(active.example),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 48.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate900 : Colors.white,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_circle_outline_rounded,
                            size: 16.r,
                            color: primaryColor,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              '"${active.example}"',
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
                                fontStyle: FontStyle.italic,
                                color: isDark
                                    ? AppColors.slate200
                                    : AppColors.slate700,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 200.ms),
          ),
        ],
      ),
    );
  }

  Widget _buildArrow() => Padding(
    padding: EdgeInsets.symmetric(horizontal: 6.w),
    child: Icon(Icons.arrow_forward_rounded, size: 18.r, color: primaryColor),
  );

  Widget _buildPill(String label, Color color, bool isDark) => Container(
    padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? 0.2 : 0.12),
      borderRadius: BorderRadius.circular(8.r),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 11.sp,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
  );

  Widget _buildNode(String emoji, String label, bool isDark) => Container(
    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
    decoration: BoxDecoration(
      color: isDark ? AppColors.slate900 : Colors.white,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: TextStyle(fontSize: 20.sp)),
        SizedBox(height: 4.h),
        Text(
          label,
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.slate200 : AppColors.slate700,
          ),
        ),
      ],
    ),
  );
}

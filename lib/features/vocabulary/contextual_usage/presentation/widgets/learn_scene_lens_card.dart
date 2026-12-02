import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';

/// Morphing scene card showing how surrounding context dictates the active
/// word, with inline focus-word pill, live TTS pulse, and trap contrast.
class LearnSceneLensCard extends StatelessWidget {
  final ContextSceneStop scene;
  final String memoryHook;
  final int stopIndex;
  final bool allExplored;
  final VoidCallback onSpeak;
  final bool isDark;

  const LearnSceneLensCard({
    super.key,
    required this.scene,
    required this.memoryHook,
    required this.stopIndex,
    required this.allExplored,
    required this.onSpeak,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final accent = scene.isTrap ? AppColors.amber500 : AppColors.indigo500;
    final wordAccent = scene.isTrap ? AppColors.rose500 : AppColors.emerald500;
    final speakingNotifier = di.sl.isRegistered<TtsService>()
        ? di.sl<TtsService>().isSpeakingNotifier
        : null;

    Widget card = RepaintBoundary(
      child: Container(
        key: Key('learn_scene_card_$stopIndex'),
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.5 : 0.35),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '${scene.sceneLabel} • ${scene.contextTag}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? accent.withValues(alpha: 0.95) : accent,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                _TtsListenButton(
                  accent: accent,
                  isDark: isDark,
                  speakingNotifier: speakingNotifier,
                  onSpeak: onSpeak,
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.slate800.withValues(alpha: 0.65)
                    : AppColors.slate50,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 17.sp,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                  children: [
                    TextSpan(text: scene.sentenceBefore),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        margin: EdgeInsets.symmetric(horizontal: 2.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: wordAccent.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: wordAccent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          scene.activeWord,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16.5.sp,
                            fontWeight: FontWeight.w800,
                            color: wordAccent,
                            decoration: scene.isTrap
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            decorationThickness: 2,
                          ),
                        ),
                      ),
                    ),
                    TextSpan(text: scene.sentenceAfter),
                  ],
                ),
                textAlign: TextAlign.center,
                softWrap: true,
              ),
            ),
            SizedBox(height: 12.h),
            _InsightRow(
              icon: scene.isTrap
                  ? Icons.auto_fix_high_rounded
                  : Icons.lightbulb_outline_rounded,
              label: scene.isTrap ? 'Natural Fix' : 'Context Meaning',
              body: scene.meaningShift,
              accent: scene.isTrap ? AppColors.amber500 : AppColors.emerald500,
              isDark: isDark,
            ),
            SizedBox(height: 8.h),
            _InsightRow(
              icon: Icons.psychology_alt_rounded,
              label: 'Why It Works Here',
              body: scene.whyItWorks,
              accent: AppColors.indigo500,
              isDark: isDark,
            ),
            if (allExplored && memoryHook.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                key: const Key('learn_memory_hook_card'),
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(
                    alpha: isDark ? 0.16 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.emerald500.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.bookmark_added_rounded,
                      color: AppColors.emerald500,
                      size: 18.r,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        memoryHook,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.slate900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (reduceMotion) return card;
    return card
        .animate(key: ValueKey('scene_$stopIndex'))
        .fadeIn(duration: 220.ms)
        .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic);
  }
}

class _TtsListenButton extends StatelessWidget {
  final Color accent;
  final bool isDark;
  final ValueListenable<bool>? speakingNotifier;
  final VoidCallback onSpeak;

  const _TtsListenButton({
    required this.accent,
    required this.isDark,
    required this.speakingNotifier,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildButton(bool isSpeaking) {
      return ScaleButton(
        onTap: onSpeak,
        child: Semantics(
          label: 'Listen to natural sentence',
          button: true,
          child: AnimatedContainer(
            key: const Key('learn_tts_button'),
            duration: const Duration(milliseconds: 180),
            constraints: BoxConstraints(minWidth: 48.w, minHeight: 48.h),
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            decoration: BoxDecoration(
              color: accent.withValues(
                alpha: isSpeaking ? 0.28 : (isDark ? 0.2 : 0.1),
              ),
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: accent.withValues(alpha: isSpeaking ? 0.8 : 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSpeaking
                      ? Icons.graphic_eq_rounded
                      : Icons.volume_up_rounded,
                  color: accent,
                  size: 20.r,
                ),
                SizedBox(width: 4.w),
                Flexible(
                  child: Text(
                    isSpeaking ? 'Playing' : 'Listen',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (speakingNotifier == null) return buildButton(false);
    return ValueListenableBuilder<bool>(
      valueListenable: speakingNotifier!,
      builder: (_, speaking, _) => buildButton(speaking),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String body;
  final Color accent;
  final bool isDark;

  const _InsightRow({
    required this.icon,
    required this.label,
    required this.body,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 18.r),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: accent,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  body,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    height: 1.4,
                    color: isDark ? Colors.white70 : AppColors.slate800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

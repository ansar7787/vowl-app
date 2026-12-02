import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_audio_controls.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/learn_collocations_box.dart';

/// Scene card showing how context selects the active word, with inline
/// focus-word pill, grammar cue, TTS controls, phrases, and trap contrast.
class LearnSceneLensCard extends StatelessWidget {
  final ContextSceneStop scene;
  final String memoryHook;
  final List<String> collocations;
  final int stopIndex;
  final bool allExplored;
  final bool isSlowSpeech;
  final VoidCallback onSpeak;
  final VoidCallback? onToggleSlowSpeech;
  final bool isDark;

  const LearnSceneLensCard({
    super.key,
    required this.scene,
    required this.memoryHook,
    required this.stopIndex,
    required this.allExplored,
    required this.onSpeak,
    required this.isDark,
    this.collocations = const [],
    this.isSlowSpeech = false,
    this.onToggleSlowSpeech,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final accent = scene.isTrap ? AppColors.amber500 : AppColors.indigo500;
    final wordAccent = scene.isTrap ? AppColors.rose500 : AppColors.emerald500;
    final grammarCue = scene.grammarCue;

    Widget card = RepaintBoundary(
      child: Container(
        key: Key('learn_scene_card_$stopIndex'),
        width: double.infinity,
        padding: ContextualUsageTokens.cardPadding,
        decoration: BoxDecoration(
          color: ContextualUsageTokens.cardSurface(isDark),
          borderRadius: BorderRadius.circular(ContextualUsageTokens.cardRadius),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
            width: 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(
                          ContextualUsageTokens.tagRadius,
                        ),
                      ),
                      child: Text(
                        '${scene.sceneLabel} · ${scene.contextTag}',
                        softWrap: true,
                        style: ContextualUsageTokens.label(
                          isDark ? accent.withValues(alpha: 0.95) : accent,
                        ),
                      ),
                    ),
                    if (grammarCue != null && grammarCue.trim().isNotEmpty)
                      Container(
                        key: const Key('learn_grammar_cue_pill'),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: ContextualUsageTokens.innerSurface(isDark),
                          borderRadius: BorderRadius.circular(
                            ContextualUsageTokens.tagRadius,
                          ),
                          border: Border.all(
                            color: ContextualUsageTokens.borderNeutral(isDark),
                          ),
                        ),
                        child: Text(
                          grammarCue,
                          softWrap: true,
                          style: ContextualUsageTokens.label(
                            ContextualUsageTokens.mutedText(isDark),
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
                ContextAudioControls(
                  accent: accent,
                  isDark: isDark,
                  isSlowSpeech: isSlowSpeech,
                  onSpeak: onSpeak,
                  onToggleSlowSpeech: onToggleSlowSpeech,
                  listenButtonKey: const Key('learn_tts_button'),
                  slowButtonKey: const Key('learn_slow_tts_btn'),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
              decoration: BoxDecoration(
                color: ContextualUsageTokens.innerSurface(isDark),
                borderRadius: BorderRadius.circular(
                  ContextualUsageTokens.innerRadius,
                ),
              ),
              child: Text.rich(
                TextSpan(
                  style: ContextualUsageTokens.prompt(isDark),
                  children: [
                    TextSpan(text: scene.sentenceBefore),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Container(
                        margin: EdgeInsets.symmetric(horizontal: 3.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: wordAccent.withValues(
                            alpha: isDark ? 0.2 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(
                            ContextualUsageTokens.tagRadius,
                          ),
                          border: Border.all(
                            color: wordAccent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          scene.activeWord,
                          style: TextStyle(
                            fontFamily: ContextualUsageTokens.fontFamily,
                            fontSize: 16.5.sp,
                            fontWeight: FontWeight.w700,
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
              label: scene.isTrap
                  ? context.tr(
                      'contextual_usage_ui.natural_fix',
                      fallback: 'Instead, use',
                    )
                  : context.tr(
                      'contextual_usage_ui.context_meaning',
                      fallback: 'Meaning',
                    ),
              body: scene.meaningShift,
              accent: scene.isTrap ? AppColors.amber500 : AppColors.emerald500,
              isDark: isDark,
            ),
            SizedBox(height: 8.h),
            _InsightRow(
              icon: Icons.psychology_alt_rounded,
              label: context.tr(
                'contextual_usage_ui.why_it_works_here',
                fallback: 'Why this fits',
              ),
              body: scene.whyItWorks,
              accent: AppColors.indigo500,
              isDark: isDark,
            ),
            SizedBox(height: 8.h),
            ContextTranslateBar(
              key: ValueKey('learn_scene_translate_$stopIndex'),
              originalText:
                  '${scene.sentenceBefore}${scene.activeWord}${scene.sentenceAfter}\n${scene.meaningShift}\n${scene.whyItWorks}',
              accentColor: accent,
              label: context.tr(
                'contextual_usage_ui.translate_meaning_label',
                fallback: 'Translate explanation',
              ),
            ),
            if (collocations.isNotEmpty) ...[
              SizedBox(height: 10.h),
              LearnCollocationsBox(collocations: collocations, isDark: isDark),
            ],
            if (allExplored && memoryHook.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                key: const Key('learn_memory_hook_card'),
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(
                    alpha: isDark ? 0.16 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.innerRadius,
                  ),
                  border: Border.all(
                    color: AppColors.emerald500.withValues(alpha: 0.35),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'contextual_usage_ui.quick_tip',
                              fallback: 'Quick tip',
                            ),
                            style: ContextualUsageTokens.label(
                              AppColors.emerald500,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            memoryHook,
                            softWrap: true,
                            style: ContextualUsageTokens.body(
                              isDark ? Colors.white : AppColors.slate900,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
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
      padding: ContextualUsageTokens.innerPadding,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
        borderRadius: BorderRadius.circular(ContextualUsageTokens.innerRadius),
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
                Text(label, style: ContextualUsageTokens.label(accent)),
                SizedBox(height: 3.h),
                Text(
                  body,
                  softWrap: true,
                  style: ContextualUsageTokens.body(
                    isDark ? Colors.white70 : AppColors.slate800,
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

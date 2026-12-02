import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_weak_pairs_store.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';

/// Compact spaced-review banner surfacing previously missed confusable pairs
/// at the top of Learn or Practice so learners reinforce weak spots cleanly.
class WeakPairsReviewCard extends StatelessWidget {
  final List<WeakPairEntry> entries;
  final ValueChanged<String> onMarkReviewed;
  final ValueChanged<String>? onSpeakExample;
  final bool isDark;

  const WeakPairsReviewCard({
    super.key,
    required this.entries,
    required this.onMarkReviewed,
    required this.isDark,
    this.onSpeakExample,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final active = entries.first;
    final accent = AppColors.amber500;

    return Container(
      key: const Key('weak_pairs_review_card'),
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 12.h),
      padding: ContextualUsageTokens.cardPadding,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(ContextualUsageTokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.4), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded, color: accent, size: 17.r),
                  SizedBox(width: 6.w),
                  Text(
                    context.tr(
                      'contextual_usage_ui.needs_review',
                      args: ['${entries.length}'],
                      fallback: 'Needs review (${entries.length})',
                    ),
                    style: ContextualUsageTokens.label(
                      isDark ? Colors.amber.shade300 : Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
              Text(
                active.displayPair,
                style: ContextualUsageTokens.body(
                  isDark ? Colors.white : AppColors.slate900,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (active.tip.isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              active.tip,
              softWrap: true,
              style: ContextualUsageTokens.body(
                isDark ? Colors.white70 : AppColors.slate700,
              ),
            ),
            SizedBox(height: 4.h),
            ContextTranslateBar(
              key: ValueKey('weak_pair_translate_${active.pairKey}'),
              originalText: active.tip,
              accentColor: accent,
            ),
          ],
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onSpeakExample != null && active.exampleSentence.isNotEmpty)
                Semantics(
                  button: true,
                  label: context.tr(
                    'contextual_usage_ui.listen',
                    fallback: 'Listen',
                  ),
                  child: ScaleButton(
                    onTap: () => onSpeakExample!(active.exampleSentence),
                    child: Container(
                      constraints: BoxConstraints(minHeight: 44.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: ContextualUsageTokens.cardSurface(isDark),
                        borderRadius: BorderRadius.circular(
                          ContextualUsageTokens.innerRadius,
                        ),
                        border: Border.all(
                          color: ContextualUsageTokens.borderNeutral(isDark),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 16.r,
                            color: AppColors.indigo500,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            context.tr(
                              'contextual_usage_ui.listen',
                              fallback: 'Listen',
                            ),
                            style: ContextualUsageTokens.label(
                              AppColors.indigo500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Semantics(
                button: true,
                label: context.tr(
                  'contextual_usage_ui.mark_reviewed',
                  fallback: 'Got it',
                ),
                child: ScaleButton(
                  onTap: () => onMarkReviewed(active.pairKey),
                  child: Container(
                    key: const Key('weak_pair_clear_btn'),
                    constraints: BoxConstraints(minHeight: 44.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500,
                      borderRadius: BorderRadius.circular(
                        ContextualUsageTokens.innerRadius,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      context.tr(
                        'contextual_usage_ui.mark_reviewed',
                        fallback: 'Got it',
                      ),
                      style: ContextualUsageTokens.label(Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

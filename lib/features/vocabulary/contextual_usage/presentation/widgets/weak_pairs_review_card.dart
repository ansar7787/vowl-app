import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_weak_pairs_store.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';

/// Slim collapsible spaced-review banner surfacing previously missed pairs
/// at the top of Learn or Practice without taking over the screen.
class WeakPairsReviewCard extends StatefulWidget {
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
  State<WeakPairsReviewCard> createState() => _WeakPairsReviewCardState();
}

class _WeakPairsReviewCardState extends State<WeakPairsReviewCard> {
  final ValueNotifier<bool> _expanded = ValueNotifier(false);

  @override
  void didUpdateWidget(covariant WeakPairsReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKey = oldWidget.entries.isNotEmpty
        ? oldWidget.entries.first.pairKey
        : null;
    final newKey = widget.entries.isNotEmpty
        ? widget.entries.first.pairKey
        : null;
    if (oldKey != newKey) {
      _expanded.value = false;
    }
  }

  @override
  void dispose() {
    _expanded.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) return const SizedBox.shrink();
    final active = widget.entries.first;
    final accent = AppColors.amber500;
    final isDark = widget.isDark;

    return ValueListenableBuilder<bool>(
      valueListenable: _expanded,
      builder: (context, isExpanded, _) {
        return Container(
          key: const Key('weak_pairs_review_card'),
          width: double.infinity,
          margin: EdgeInsets.only(bottom: 10.h),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(
              ContextualUsageTokens.innerRadius,
            ),
            border: Border.all(
              color: accent.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const Key('weak_pair_expand_toggle'),
                      borderRadius: BorderRadius.circular(8.r),
                      onTap: () => _expanded.value = !isExpanded,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.h),
                        child: Row(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              color: accent,
                              size: 18.r,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Wrap(
                                spacing: 6.w,
                                runSpacing: 2.h,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    context.tr(
                                      'contextual_usage_ui.needs_review',
                                      args: ['${widget.entries.length}'],
                                      fallback:
                                          'Needs review (${widget.entries.length})',
                                    ),
                                    softWrap: true,
                                    style: ContextualUsageTokens.label(
                                      isDark
                                          ? Colors.amber.shade300
                                          : Colors.amber.shade900,
                                    ),
                                  ),
                                  Text(
                                    active.displayPair,
                                    softWrap: true,
                                    style: ContextualUsageTokens.body(
                                      isDark
                                          ? Colors.white
                                          : AppColors.slate900,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isExpanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 20.r,
                              color: isDark
                                  ? Colors.amber.shade300
                                  : Colors.amber.shade900,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  ScaleButton(
                    debounceDuration: const Duration(milliseconds: 160),
                    onTap: () {
                      TtsSpeakerButtonWidget.stopAll();
                      widget.onMarkReviewed(active.pairKey);
                    },
                    child: Container(
                      key: const Key('weak_pair_clear_btn'),
                      constraints: BoxConstraints(minHeight: 44.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500,
                        borderRadius: BorderRadius.circular(
                          ContextualUsageTokens.tagRadius,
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
                ],
              ),
              if (isExpanded) ...[
                if (active.tip.isNotEmpty) ...[
                  SizedBox(height: 8.h),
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
                if (widget.onSpeakExample != null &&
                    active.exampleSentence.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ScaleButton(
                      debounceDuration: const Duration(milliseconds: 160),
                      onTap: () =>
                          widget.onSpeakExample!(active.exampleSentence),
                      child: Container(
                        key: const Key('weak_pair_listen_btn'),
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
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

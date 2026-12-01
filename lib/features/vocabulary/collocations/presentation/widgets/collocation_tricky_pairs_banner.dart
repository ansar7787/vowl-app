import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Dismissible refresher card surfacing missed collocations & weak patterns.
class CollocationTrickyPairsBanner extends StatelessWidget {
  final List<String> pairs;
  final List<CollocationMistakeEntry> entries;
  final String? weakPatternFamily;
  final String? activeAudioLabel;
  final ValueChanged<String> onSpeakPair;
  final ValueChanged<String> onDismissPair;

  const CollocationTrickyPairsBanner({
    super.key,
    required this.pairs,
    this.entries = const [],
    this.weakPatternFamily,
    required this.activeAudioLabel,
    required this.onSpeakPair,
    required this.onDismissPair,
  });

  @override
  Widget build(BuildContext context) {
    final visibleEntries = entries.isNotEmpty
        ? entries.take(4).toList()
        : pairs.take(4).map((p) => CollocationMistakeEntry(pair: p)).toList();
    if (visibleEntries.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bannerAccent = isDark ? AppColors.amber400 : AppColors.amber900;
    final summaryForTranslation = visibleEntries
        .map((e) => e.trap != null ? '${e.pair} (not ${e.trap})' : e.pair)
        .join(', ');

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: AppColors.amber500.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: CollocationTranslatableArea(
        textToTranslate: summaryForTranslation,
        primaryColor: bannerAccent,
        buttonSize: 17,
        bannerMargin: EdgeInsets.only(top: 10.h),
        builder: (context, translateAction, translatedBanner) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bookmark_added_rounded,
                    color: AppColors.amber600,
                    size: 18.r,
                  ),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      context.tr(
                        'collocations_ui.tricky_pairs_title',
                        fallback: 'Phrases to review',
                      ),
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: bannerAccent,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  translateAction,
                ],
              ),
              if (weakPatternFamily != null &&
                  weakPatternFamily!.isNotEmpty) ...[
                SizedBox(height: 6.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    context.tr(
                      'collocations_ui.weak_pattern_insight',
                      args: [weakPatternFamily!],
                      fallback: 'Pattern to watch: $weakPatternFamily',
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.amber200 : AppColors.amber900,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 6.h),
              Text(
                context.tr(
                  'collocations_ui.tricky_pairs_hint',
                  fallback: 'Tap to hear it again, or clear when you know it.',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: visibleEntries.map((entry) {
                  final isSpeaking = activeAudioLabel == entry.pair;
                  final chipText = entry.trap != null
                      ? '${entry.pair} (not ${entry.trap})'
                      : entry.pair;
                  return Container(
                    decoration: BoxDecoration(
                      color: isSpeaking
                          ? AppColors.amber500.withValues(alpha: 0.22)
                          : (isDark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: AppColors.amber500.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Semantics(
                            button: true,
                            label: 'Hear phrase ${entry.pair}',
                            child: ScaleButton(
                              debounceDuration: const Duration(
                                milliseconds: 120,
                              ),
                              onTap: () => onSpeakPair(entry.pair),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  10.w,
                                  8.h,
                                  6.w,
                                  8.h,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isSpeaking
                                          ? Icons.graphic_eq_rounded
                                          : Icons.volume_up_rounded,
                                      size: 15.r,
                                      color: AppColors.amber600,
                                    ),
                                    SizedBox(width: 5.w),
                                    Flexible(
                                      child: Text(
                                        chipText,
                                        softWrap: true,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.slate900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Dismiss tricky pair ${entry.pair}',
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: BoxConstraints(
                              minWidth: 32.w,
                              minHeight: 32.h,
                            ),
                            padding: EdgeInsets.zero,
                            iconSize: 16.r,
                            onPressed: () => onDismissPair(entry.pair),
                            icon: Icon(
                              Icons.close_rounded,
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              ?translatedBanner,
            ],
          );
        },
      ),
    );
  }
}

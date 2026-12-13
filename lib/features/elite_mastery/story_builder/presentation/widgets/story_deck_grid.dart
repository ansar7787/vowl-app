import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';

/// Responsive deck of remaining unstitched story cards for Mastery Story Builder.
///
/// Uses full-width compact cards below `420dp` (preventing cramped columns on
/// 320dp phones) and a clean 2-column wrap layout on wider screens (`>= 420dp`).
class StoryDeckGrid extends StatelessWidget {
  final List<String> sentences;
  final List<int> remainingIndices;
  final List<String> linkCues;
  final bool isHintVisible;
  final ThemeResult theme;
  final ValueChanged<int> onCardTap;

  const StoryDeckGrid({
    super.key,
    required this.sentences,
    required this.remainingIndices,
    required this.linkCues,
    required this.isHintVisible,
    required this.theme,
    required this.onCardTap,
  });

  static const double _kTwoColumnBreakpoint = 420.0;

  @override
  Widget build(BuildContext context) {
    if (remainingIndices.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= _kTwoColumnBreakpoint;
        if (!useTwoColumns) {
          return Column(
            key: const Key('mastery_deck_column'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < remainingIndices.length; i++) ...[
                _DeckCard(
                  sentenceIndex: remainingIndices[i],
                  sentence: sentences[remainingIndices[i]],
                  matchedCue: isHintVisible
                      ? _findCueInSentence(
                          sentences[remainingIndices[i]],
                          linkCues,
                        )
                      : null,
                  theme: theme,
                  onTap: () => onCardTap(remainingIndices[i]),
                ),
                if (i < remainingIndices.length - 1) SizedBox(height: 8.h),
              ],
            ],
          );
        }

        final spacing = 10.w;
        final cardWidth = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          key: const Key('mastery_deck_wrap'),
          spacing: spacing,
          runSpacing: 10.h,
          children: [
            for (final idx in remainingIndices)
              SizedBox(
                width: cardWidth,
                child: _DeckCard(
                  sentenceIndex: idx,
                  sentence: sentences[idx],
                  matchedCue: isHintVisible
                      ? _findCueInSentence(sentences[idx], linkCues)
                      : null,
                  theme: theme,
                  onTap: () => onCardTap(idx),
                ),
              ),
          ],
        );
      },
    );
  }

  String? _findCueInSentence(String sentence, List<String> cues) {
    final lower = sentence.toLowerCase();
    for (final cue in cues) {
      if (lower.contains(cue.toLowerCase())) return cue;
    }
    return null;
  }
}

class _DeckCard extends StatelessWidget {
  final int sentenceIndex;
  final String sentence;
  final String? matchedCue;
  final ThemeResult theme;
  final VoidCallback onTap;

  const _DeckCard({
    required this.sentenceIndex,
    required this.sentence,
    required this.matchedCue,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final span = StoryBuilderController.splitHighlightSpan(
      sentence,
      matchedCue,
    );

    return ScaleButton(
      key: Key('mastery_deck_card_$sentenceIndex'),
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: dark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: theme.primaryColor.withValues(alpha: dark ? 0.35 : 0.28),
              width: 1.2,
            ),
            boxShadow: dark
                ? const []
                : [
                    BoxShadow(
                      color: theme.primaryColor.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4.w,
                height: 28.h,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                      color: ElitePhaseHelper.primaryInk(context),
                    ),
                    children: [
                      TextSpan(text: span.before),
                      if (span.match.isNotEmpty)
                        TextSpan(
                          text: span.match,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ElitePhaseHelper.accentInk(
                              context,
                              AppColors.indigo400,
                              AppColors.indigo600,
                            ),
                            backgroundColor: AppColors.indigo500.withValues(
                              alpha: dark ? 0.2 : 0.1,
                            ),
                          ),
                        ),
                      TextSpan(text: span.after),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                Icons.north_west_rounded,
                size: 16.r,
                color: theme.primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

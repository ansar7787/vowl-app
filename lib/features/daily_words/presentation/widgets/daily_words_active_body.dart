import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_word_card_back.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_word_card_front.dart';

/// Active flashcard stage + bottom flip / Got-It / Review-Later action dock
/// for [DailyWordsScreen].
class DailyWordsActiveBody extends StatelessWidget {
  final DailyWord word;
  final bool isFront;
  final bool reduceMotion;
  final bool isTranslating;
  final String? translatedWord;
  final String? translatedDefinition;
  final String? translatedExample;
  final ScrollController scrollController;
  final VoidCallback onToggleFlip;
  final VoidCallback onSpeakWord;
  final VoidCallback onSpeakSlow;
  final VoidCallback onSpeakExample;
  final VoidCallback? onSpeakTranslatedWord;
  final VoidCallback? onSpeakTranslatedDef;
  final VoidCallback? onSpeakTranslatedExample;
  final VoidCallback onTranslate;
  final VoidCallback onReviewLater;
  final VoidCallback onGotIt;

  const DailyWordsActiveBody({
    super.key,
    required this.word,
    required this.isFront,
    required this.reduceMotion,
    required this.isTranslating,
    required this.translatedWord,
    required this.translatedDefinition,
    required this.translatedExample,
    required this.scrollController,
    required this.onToggleFlip,
    required this.onSpeakWord,
    required this.onSpeakSlow,
    required this.onSpeakExample,
    this.onSpeakTranslatedWord,
    this.onSpeakTranslatedDef,
    this.onSpeakTranslatedExample,
    required this.onTranslate,
    required this.onReviewLater,
    required this.onGotIt,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final emerald = context.isDark
        ? AppColors.emerald500
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber500 : AppColors.amber600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey('${word.id}_$isFront'),
                    child: isFront
                        ? DailyWordCardFront(
                            word: word,
                            onFlip: onToggleFlip,
                            onSpeak: onSpeakWord,
                            onSpeakSlow: onSpeakSlow,
                            onSpeakTranslated: onSpeakTranslatedWord,
                            onTranslate: onTranslate,
                            isTranslating: isTranslating,
                            translatedWord: translatedWord,
                          )
                        : DailyWordCardBack(
                            word: word,
                            onFlip: onToggleFlip,
                            scrollController: scrollController,
                            onSpeak: onSpeakWord,
                            onSpeakExample: onSpeakExample,
                            onSpeakTranslatedDef: onSpeakTranslatedDef,
                            onSpeakTranslatedExample: onSpeakTranslatedExample,
                            onTranslate: onTranslate,
                            isTranslating: isTranslating,
                            translatedDefinition: translatedDefinition,
                            translatedExample: translatedExample,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (isFront)
                VowlBentoButton(
                  key: const ValueKey('flip_btn'),
                  label: context.tr(
                    'daily_words.show_definition',
                    fallback: 'Show Meaning',
                  ),
                  leadingIcon: Icons.visibility_rounded,
                  borderRadius: 14,
                  minHeight: 52,
                  onTap: onToggleFlip,
                )
              else
                Row(
                  key: const ValueKey('actions_row'),
                  children: [
                    Expanded(
                      child: VowlBentoButton(
                        key: const ValueKey('skip_btn'),
                        label: context.tr(
                          'daily_words.skip',
                          fallback: 'Review Later',
                        ),
                        leadingIcon: Icons.replay_rounded,
                        backgroundColor: tokens.surface,
                        foregroundColor: amber,
                        borderColor: amber.withValues(alpha: 0.45),
                        borderRadius: 14,
                        minHeight: 52,
                        onTap: onReviewLater,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: VowlBentoButton(
                        key: const ValueKey('learned_btn'),
                        label: context.tr('daily_words.got_it', fallback: 'Got It'),
                        leadingIcon: Icons.check_rounded,
                        backgroundColor: emerald,
                        foregroundColor: Colors.white,
                        borderRadius: 14,
                        minHeight: 52,
                        onTap: onGotIt,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

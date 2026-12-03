import 'package:flutter/material.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translate_bar.dart';

/// Inline native translation control with back-to-English toggle and translated TTS.
class IdiomsTranslateBar extends StatelessWidget {
  final String originalText;
  final Color accentColor;
  final String label;

  const IdiomsTranslateBar({
    super.key,
    required this.originalText,
    required this.accentColor,
    this.label = 'Translate',
  });

  @override
  Widget build(BuildContext context) {
    return VocabularyTranslateBar(
      originalText: originalText,
      accentColor: accentColor,
      label: label,
      backToEnglishLabel: context.tr(
        'idioms_game.back_to_english',
        fallback: 'Back to English',
      ),
      showTranslationLabel: context.tr(
        'idioms_game.show_translation',
        fallback: 'Show translation',
      ),
    );
  }
}

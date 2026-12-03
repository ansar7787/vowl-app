import 'package:flutter/material.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translate_bar.dart';

/// Compact inline native-language translation bar shared across Phrasal Verbs
/// Learn, Practice, and Mastery feedback widgets.
class PhrasalTranslateBar extends StatelessWidget {
  final String originalText;
  final Color accentColor;
  final String label;

  const PhrasalTranslateBar({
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
      preWarmOnTranslate: false,
    );
  }
}

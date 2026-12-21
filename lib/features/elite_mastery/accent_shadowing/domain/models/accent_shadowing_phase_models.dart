import 'package:flutter/foundation.dart';
import 'package:vowl/core/domain/utils/phase_parse_utils.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';

/// Immutable Learn Phase item for Accent Shadowing ("Flat vs. Native Decoder").
@immutable
class AccentShadowingLearnItem {
  final String targetPhrase;
  final String flatBreakdown;
  final String nativeSpokenGuide;
  final String ipa;
  final String scenario;
  final String mouthTip;
  final List<String> linkingNotes;
  final double speedLevel;
  final String cefr;
  final String intonationTone;
  final Set<int> stressIndices;
  final String explanation;
  final List<String> words;

  const AccentShadowingLearnItem({
    required this.targetPhrase,
    required this.flatBreakdown,
    required this.nativeSpokenGuide,
    required this.ipa,
    required this.scenario,
    required this.mouthTip,
    required this.linkingNotes,
    required this.speedLevel,
    required this.cefr,
    required this.intonationTone,
    required this.stressIndices,
    required this.explanation,
    required this.words,
  });

  factory AccentShadowingLearnItem.fromJson(Map<String, dynamic> json) {
    final targetPhrase = PhaseParseUtils.asString(json['targetPhrase']);
    final flatBreakdown = json['flatBreakdown'] is String
        ? json['flatBreakdown'] as String
        : AccentShadowingEvaluator.toSpacedFlatText(targetPhrase);
    final nativeSpokenGuide = json['nativeSpokenGuide'] is String
        ? json['nativeSpokenGuide'] as String
        : targetPhrase;

    return AccentShadowingLearnItem(
      targetPhrase: targetPhrase,
      flatBreakdown: flatBreakdown,
      nativeSpokenGuide: nativeSpokenGuide,
      ipa: PhaseParseUtils.asString(json['ipa']),
      scenario: PhaseParseUtils.asString(json['scenario']),
      mouthTip: PhaseParseUtils.asString(json['mouthTip']),
      linkingNotes: PhaseParseUtils.asStringList(json['linkingNotes']),
      speedLevel: PhaseParseUtils.asDouble(json['speedLevel'], fallback: 0.85),
      cefr: PhaseParseUtils.asString(json['cefr']).trim(),
      intonationTone: PhaseParseUtils.asString(
        json['intonationTone'],
        fallback: 'fall',
      ),
      stressIndices: PhaseParseUtils.asIntList(json['stressIndices']).toSet(),
      explanation: PhaseParseUtils.asString(json['explanation']),
      words: targetPhrase
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList(),
    );
  }
}

/// Immutable Practice Phase item for Accent Shadowing ("Fading-Cue Coaching Lab").
@immutable
class AccentShadowingPracticeItem {
  final String targetPhrase;
  final List<String> words;
  final Set<int> anchorIndices;
  final List<String> acceptedVariants;
  final String spokenCues;
  final String ipa;
  final String scenario;
  final String cefr;
  final String intonationTone;
  final int? targetWpm;
  final String hint;
  final String explanation;
  final String instruction;
  final double speedLevel;
  final int paceDurationMs;

  const AccentShadowingPracticeItem({
    required this.targetPhrase,
    required this.words,
    required this.anchorIndices,
    required this.acceptedVariants,
    required this.spokenCues,
    required this.ipa,
    required this.scenario,
    required this.cefr,
    required this.intonationTone,
    required this.targetWpm,
    required this.hint,
    required this.explanation,
    required this.instruction,
    required this.speedLevel,
    required this.paceDurationMs,
  });

  factory AccentShadowingPracticeItem.fromJson(Map<String, dynamic> json) {
    final targetPhrase = PhaseParseUtils.asString(json['targetPhrase']);
    final parsedWords = PhaseParseUtils.asStringList(json['words']);
    final words = json['words'] is List
        ? parsedWords
        : targetPhrase
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .toList();

    final anchorIndices = json['anchorIndices'] is List
        ? PhaseParseUtils.asIntList(json['anchorIndices']).toSet()
        : const <int>{0};

    return AccentShadowingPracticeItem(
      targetPhrase: targetPhrase,
      words: words,
      anchorIndices: anchorIndices,
      acceptedVariants: PhaseParseUtils.asStringList(json['acceptedVariants']),
      spokenCues: json['spokenCues'] is String
          ? json['spokenCues'] as String
          : targetPhrase,
      ipa: PhaseParseUtils.asString(json['ipa']),
      scenario: PhaseParseUtils.asString(json['scenario']),
      cefr: PhaseParseUtils.asString(json['cefr']).trim(),
      intonationTone: PhaseParseUtils.asString(
        json['intonationTone'],
        fallback: 'fall',
      ),
      targetWpm: (json['targetWpm'] as num?)?.toInt(),
      hint: PhaseParseUtils.asString(json['hint']),
      explanation: PhaseParseUtils.asString(json['explanation']),
      instruction: PhaseParseUtils.asString(json['instruction']),
      speedLevel: PhaseParseUtils.asDouble(json['speedLevel'], fallback: 0.90),
      paceDurationMs: PhaseParseUtils.asInt(
        json['paceDurationMs'],
        fallback: 2200,
      ),
    );
  }
}

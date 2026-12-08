import 'package:flutter/foundation.dart';

/// A floating bubble option in Round 1 (**Echo Bubbles**).
@immutable
class BubbleChoice {
  final String id;
  final String emoji;
  final String label;
  final bool isCorrect;

  const BubbleChoice({
    required this.id,
    required this.emoji,
    required this.label,
    required this.isCorrect,
  });

  factory BubbleChoice.fromJson(Map<String, dynamic> json) {
    return BubbleChoice(
      id: (json['id'] as String?) ?? '',
      emoji: (json['emoji'] as String?) ?? '✨',
      label: (json['label'] as String?) ?? '',
      isCorrect: (json['isCorrect'] as bool?) ?? false,
    );
  }
}

/// Round 1 data model: listen to an everyday phrase and pop matching scene bubbles.
@immutable
class EchoBubblesRound {
  final String id;
  final String audioText;
  final String captionHint;
  final String promptLabel;
  final String hintText;
  final List<BubbleChoice> bubbles;

  const EchoBubblesRound({
    required this.id,
    required this.audioText,
    required this.captionHint,
    required this.promptLabel,
    required this.hintText,
    required this.bubbles,
  });

  int get requiredCount => bubbles.where((b) => b.isCorrect).length;

  factory EchoBubblesRound.fromJson(Map<String, dynamic> json) {
    final rawBubbles = (json['bubbles'] as List<dynamic>?) ?? const [];
    return EchoBubblesRound(
      id: (json['id'] as String?) ?? 'echo_default',
      audioText: (json['audioText'] as String?) ?? '',
      captionHint: (json['captionHint'] as String?) ?? '',
      promptLabel: (json['promptLabel'] as String?) ?? '',
      hintText: (json['hintText'] as String?) ?? '',
      bubbles: rawBubbles
          .whereType<Map<String, dynamic>>()
          .map(BubbleChoice.fromJson)
          .toList(),
    );
  }
}

/// A glowing replacement orb in Round 2 (**Glitch Zap**).
@immutable
class OrbReplacement {
  final String word;
  final bool isCorrect;

  const OrbReplacement({required this.word, required this.isCorrect});

  factory OrbReplacement.fromJson(Map<String, dynamic> json) {
    return OrbReplacement(
      word: (json['word'] as String?) ?? '',
      isCorrect: (json['isCorrect'] as bool?) ?? false,
    );
  }
}

/// Round 2 data model: tap the static-glitching word in a chat bubble, then snap the fit.
@immutable
class GlitchZapRound {
  final String id;
  final String speakerEmoji;
  final String promptTag;
  final String instruction;
  final String hintText;
  final List<String> tokens;
  final int glitchIndex;
  final List<OrbReplacement> replacementOrbs;

  const GlitchZapRound({
    required this.id,
    required this.speakerEmoji,
    required this.promptTag,
    required this.instruction,
    required this.hintText,
    required this.tokens,
    required this.glitchIndex,
    required this.replacementOrbs,
  });

  factory GlitchZapRound.fromJson(Map<String, dynamic> json) {
    final rawTokens = (json['tokens'] as List<dynamic>?) ?? const [];
    final rawOrbs = (json['replacementOrbs'] as List<dynamic>?) ?? const [];
    return GlitchZapRound(
      id: (json['id'] as String?) ?? 'glitch_default',
      speakerEmoji: (json['speakerEmoji'] as String?) ?? '🦉',
      promptTag: (json['promptTag'] as String?) ?? '',
      instruction: (json['instruction'] as String?) ?? '',
      hintText: (json['hintText'] as String?) ?? '',
      tokens: rawTokens.map((e) => e.toString()).toList(),
      glitchIndex: (json['glitchIndex'] as num?)?.toInt() ?? 0,
      replacementOrbs: rawOrbs
          .whereType<Map<String, dynamic>>()
          .map(OrbReplacement.fromJson)
          .toList(),
    );
  }
}

/// Round 3 data model: tap orbiting phrase rune stones in natural order.
@immutable
class RuneLockRound {
  final String id;
  final String situationEmoji;
  final String situationPrompt;
  final String hintText;
  final List<String> orderedChunks;
  final String audioAfterSnap;

  const RuneLockRound({
    required this.id,
    required this.situationEmoji,
    required this.situationPrompt,
    required this.hintText,
    required this.orderedChunks,
    required this.audioAfterSnap,
  });

  factory RuneLockRound.fromJson(Map<String, dynamic> json) {
    final rawChunks = (json['orderedChunks'] as List<dynamic>?) ?? const [];
    return RuneLockRound(
      id: (json['id'] as String?) ?? 'rune_default',
      situationEmoji: (json['situationEmoji'] as String?) ?? '✨',
      situationPrompt: (json['situationPrompt'] as String?) ?? '',
      hintText: (json['hintText'] as String?) ?? '',
      orderedChunks: rawChunks.map((e) => e.toString()).toList(),
      audioAfterSnap: (json['audioAfterSnap'] as String?) ?? '',
    );
  }
}

/// Parsed bundle containing all adaptive branches of the Egg-Crack mini-game.
@immutable
class EggChallengeBundle {
  final EchoBubblesRound entryEcho;
  final List<EchoBubblesRound> echoVariants;
  final Map<String, GlitchZapRound> glitchBranches;
  final Map<String, List<GlitchZapRound>> glitchVariantPools;
  final Map<String, RuneLockRound> runeBranches;
  final Map<String, List<RuneLockRound>> runeVariantPools;

  const EggChallengeBundle({
    required this.entryEcho,
    this.echoVariants = const [],
    required this.glitchBranches,
    this.glitchVariantPools = const {},
    required this.runeBranches,
    this.runeVariantPools = const {},
  });

  List<EchoBubblesRound> get echoPool => [entryEcho, ...echoVariants];

  GlitchZapRound glitchForBranch(String branch) =>
      glitchBranches[branch] ?? glitchBranches.values.first;

  List<GlitchZapRound> glitchPoolForBranch(String branch) {
    final base = glitchForBranch(branch);
    final variants = glitchVariantPools[branch] ?? const [];
    return [base, ...variants];
  }

  RuneLockRound runeForBranch(String branch) =>
      runeBranches[branch] ?? runeBranches.values.first;

  List<RuneLockRound> runePoolForBranch(String branch) {
    final base = runeForBranch(branch);
    final variants = runeVariantPools[branch] ?? const [];
    return [base, ...variants];
  }

  factory EggChallengeBundle.fromJson(Map<String, dynamic> json) {
    final echoMap =
        (json['echoBubbles'] as Map<String, dynamic>?) ?? const {};
    final glitchMap =
        (json['glitchZap'] as Map<String, dynamic>?) ?? const {};
    final runeMap = (json['runeLock'] as Map<String, dynamic>?) ?? const {};

    final entryEchoJson =
        (echoMap['entry'] as Map<String, dynamic>?) ?? const {};
    final rawEchoVariants =
        (echoMap['variants'] as List<dynamic>?) ?? const [];

    final glitchBranches = <String, GlitchZapRound>{};
    final glitchVariantPools = <String, List<GlitchZapRound>>{};
    for (final entry in glitchMap.entries) {
      if (entry.value is Map<String, dynamic>) {
        glitchBranches[entry.key] = GlitchZapRound.fromJson(
          entry.value as Map<String, dynamic>,
        );
      } else if (entry.key.endsWith('Variants') && entry.value is List) {
        final branchKey = entry.key.substring(
          0,
          entry.key.length - 'Variants'.length,
        );
        glitchVariantPools[branchKey] = (entry.value as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(GlitchZapRound.fromJson)
            .toList();
      }
    }

    final runeBranches = <String, RuneLockRound>{};
    final runeVariantPools = <String, List<RuneLockRound>>{};
    for (final entry in runeMap.entries) {
      if (entry.value is Map<String, dynamic>) {
        runeBranches[entry.key] = RuneLockRound.fromJson(
          entry.value as Map<String, dynamic>,
        );
      } else if (entry.key.endsWith('Variants') && entry.value is List) {
        final branchKey = entry.key.substring(
          0,
          entry.key.length - 'Variants'.length,
        );
        runeVariantPools[branchKey] = (entry.value as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(RuneLockRound.fromJson)
            .toList();
      }
    }

    return EggChallengeBundle(
      entryEcho: EchoBubblesRound.fromJson(entryEchoJson),
      echoVariants: rawEchoVariants
          .whereType<Map<String, dynamic>>()
          .map(EchoBubblesRound.fromJson)
          .toList(),
      glitchBranches: glitchBranches,
      glitchVariantPools: glitchVariantPools,
      runeBranches: runeBranches,
      runeVariantPools: runeVariantPools,
    );
  }
}

import 'package:meta/meta.dart';

/// Single particle branch inside the Learn phase 3-beat Action Timeline.
@immutable
class TimelineParticleOption {
  final String particle;
  final String phrase;
  final bool isTarget;
  final String beforeEmoji;
  final String beforeLabel;
  final String afterEmoji;
  final String afterLabel;
  final String meaning;
  final String example;
  final String textToSpeak;

  const TimelineParticleOption({
    required this.particle,
    required this.phrase,
    required this.isTarget,
    required this.beforeEmoji,
    required this.beforeLabel,
    required this.afterEmoji,
    required this.afterLabel,
    required this.meaning,
    required this.example,
    required this.textToSpeak,
  });

  factory TimelineParticleOption.fromJson(Map<String, dynamic> json) {
    final phrase = (json['phrase'] ?? '').toString();
    final example = (json['example'] ?? '').toString();
    return TimelineParticleOption(
      particle: (json['particle'] ?? '').toString(),
      phrase: phrase,
      isTarget: json['isTarget'] as bool? ?? false,
      beforeEmoji: (json['beforeEmoji'] ?? '⏳').toString(),
      beforeLabel: (json['beforeLabel'] ?? '').toString(),
      afterEmoji: (json['afterEmoji'] ?? '✅').toString(),
      afterLabel: (json['afterLabel'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
      example: example,
      textToSpeak: (json['textToSpeak'] ?? '$phrase. $example').toString(),
    );
  }
}

/// Contrasts the physical action with its everyday idiomatic sense.
@immutable
class PhysicalVsIdiomBridge {
  final String physical;
  final String idiom;

  const PhysicalVsIdiomBridge({required this.physical, required this.idiom});

  factory PhysicalVsIdiomBridge.fromJson(Map<String, dynamic> json) {
    return PhysicalVsIdiomBridge(
      physical: (json['physical'] ?? '').toString(),
      idiom: (json['idiom'] ?? '').toString(),
    );
  }
}

/// Interactive object/pronoun split demonstration for Learn phase.
@immutable
class SeparabilityDemo {
  final String nounLabel;
  final String pronounLabel;
  final String nounSplit;
  final String nounTogether;
  final String pronounValid;
  final String pronounInvalid;
  final String rule;

  const SeparabilityDemo({
    required this.nounLabel,
    required this.pronounLabel,
    required this.nounSplit,
    required this.nounTogether,
    required this.pronounValid,
    required this.pronounInvalid,
    required this.rule,
  });

  factory SeparabilityDemo.fromJson(Map<String, dynamic> json) {
    return SeparabilityDemo(
      nounLabel: (json['nounLabel'] ?? 'the item').toString(),
      pronounLabel: (json['pronounLabel'] ?? 'it').toString(),
      nounSplit: (json['nounSplit'] ?? '').toString(),
      nounTogether: (json['nounTogether'] ?? '').toString(),
      pronounValid: (json['pronounValid'] ?? '').toString(),
      pronounInvalid: (json['pronounInvalid'] ?? '').toString(),
      rule: (json['rule'] ?? '').toString(),
    );
  }
}

/// Common learner pitfall note shown in Learn phase.
@immutable
class CommonMistakeNote {
  final String wrong;
  final String right;
  final String why;

  const CommonMistakeNote({
    required this.wrong,
    required this.right,
    required this.why,
  });

  factory CommonMistakeNote.fromJson(Map<String, dynamic> json) {
    return CommonMistakeNote(
      wrong: (json['wrong'] ?? '').toString(),
      right: (json['right'] ?? '').toString(),
      why: (json['why'] ?? '').toString(),
    );
  }
}

/// Rich Learn-phase curriculum item for a single phrasal verb.
@immutable
class PhrasalLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String topicEmoji;
  final String verb;
  final String targetParticle;
  final String word;
  final String pronunciationTip;
  final String formalEquivalent;
  final bool separable;
  final List<TimelineParticleOption> timelineParticles;
  final PhysicalVsIdiomBridge physicalVsIdiom;
  final SeparabilityDemo splitDemo;
  final CommonMistakeNote commonMistake;

  const PhrasalLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.topicEmoji,
    required this.verb,
    required this.targetParticle,
    required this.word,
    required this.pronunciationTip,
    required this.formalEquivalent,
    required this.separable,
    required this.timelineParticles,
    required this.physicalVsIdiom,
    required this.splitDemo,
    required this.commonMistake,
  });

  factory PhrasalLearnItem.fromJson(Map<String, dynamic> json) {
    final timeline = (json['timelineParticles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TimelineParticleOption.fromJson)
        .toList();
    return PhrasalLearnItem(
      id: (json['id'] ?? '').toString(),
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: (json['cefr'] ?? 'A2').toString(),
      topicEmoji: (json['topicEmoji'] ?? '📘').toString(),
      verb: (json['verb'] ?? '').toString(),
      targetParticle: (json['targetParticle'] ?? '').toString(),
      word: (json['word'] ?? '').toString(),
      pronunciationTip: (json['pronunciationTip'] ?? '').toString(),
      formalEquivalent: (json['formalEquivalent'] ?? '').toString(),
      separable: json['separable'] as bool? ?? true,
      timelineParticles: timeline,
      physicalVsIdiom: PhysicalVsIdiomBridge.fromJson(
        (json['physicalVsIdiom'] as Map<String, dynamic>?) ?? const {},
      ),
      splitDemo: SeparabilityDemo.fromJson(
        (json['splitDemo'] as Map<String, dynamic>?) ?? const {},
      ),
      commonMistake: CommonMistakeNote.fromJson(
        (json['commonMistake'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

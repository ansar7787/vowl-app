import 'package:flutter/foundation.dart';

/// Immutable representation of one pole in an antonym split-curtain scene.
@immutable
class LearnSideData {
  final String word;
  final String ipa;
  final String partOfSpeech;
  final String sideEmoji;
  final String headline;
  final String sentence;
  final String outcome;

  const LearnSideData({
    required this.word,
    required this.ipa,
    required this.partOfSpeech,
    this.sideEmoji = '',
    required this.headline,
    required this.sentence,
    required this.outcome,
  });

  factory LearnSideData.fromJson(Map<String, dynamic> json) => LearnSideData(
    word: (json['word'] as String? ?? '').trim(),
    ipa: (json['ipa'] as String? ?? '').trim(),
    partOfSpeech: (json['partOfSpeech'] as String? ?? '').trim(),
    sideEmoji: (json['sideEmoji'] as String? ?? '').trim(),
    headline: (json['headline'] as String? ?? '').trim(),
    sentence: (json['sentence'] as String? ?? '').trim(),
    outcome: (json['outcome'] as String? ?? '').trim(),
  );
}

/// Immutable Learn phase quest item powering the Split-Curtain Wipe Card.
@immutable
class AntonymLearnPair {
  final String id;
  final int level;
  final String cefr;
  final String topicEmoji;
  final String sceneContext;
  final LearnSideData leftSide;
  final LearnSideData rightSide;
  final String confusableWord;
  final String confusableNote;
  final Map<String, String> confusableNotesLocalized;
  final String nativeTip;
  final Map<String, String> nativeTipsLocalized;

  const AntonymLearnPair({
    required this.id,
    required this.level,
    required this.cefr,
    required this.topicEmoji,
    required this.sceneContext,
    required this.leftSide,
    required this.rightSide,
    required this.confusableWord,
    required this.confusableNote,
    this.confusableNotesLocalized = const {},
    required this.nativeTip,
    this.nativeTipsLocalized = const {},
  });

  /// Returns a localized nuance note when available for [languageCode], else `null`.
  String? localizedConfusableNote(String languageCode) {
    final code = languageCode.trim().toLowerCase();
    final match = confusableNotesLocalized[code];
    return (match != null && match.trim().isNotEmpty) ? match : null;
  }

  /// Returns a localized native-speaker tip when available for [languageCode], else `null`.
  String? localizedNativeTip(String languageCode) {
    final code = languageCode.trim().toLowerCase();
    final match = nativeTipsLocalized[code];
    return (match != null && match.trim().isNotEmpty) ? match : null;
  }

  static Map<String, String> _parseLocalizedMap(dynamic raw) {
    if (raw is! Map) return const {};
    return <String, String>{
      for (final e in raw.entries)
        e.key.toString().trim().toLowerCase(): e.value.toString().trim(),
    };
  }

  factory AntonymLearnPair.fromJson(Map<String, dynamic> json) {
    final leftJson = json['leftSide'] as Map<String, dynamic>? ?? const {};
    final rightJson = json['rightSide'] as Map<String, dynamic>? ?? const {};
    return AntonymLearnPair(
      id: json['id'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr'] as String? ?? 'A2',
      topicEmoji: json['topicEmoji'] as String? ?? '🔄',
      sceneContext: json['sceneContext'] as String? ?? 'Real-Life Contrast',
      leftSide: LearnSideData.fromJson(leftJson),
      rightSide: LearnSideData.fromJson(rightJson),
      confusableWord: json['confusableWord'] as String? ?? '',
      confusableNote: json['confusableNote'] as String? ?? '',
      confusableNotesLocalized: _parseLocalizedMap(
        json['confusableNotesLocalized'],
      ),
      nativeTip: json['nativeTip'] as String? ?? '',
      nativeTipsLocalized: _parseLocalizedMap(json['nativeTipsLocalized']),
    );
  }
}

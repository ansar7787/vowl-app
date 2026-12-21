import 'package:flutter/foundation.dart';
import 'package:vowl/features/elite_mastery/data/services/elite_local_progress_store.dart';

/// Saved mistake record stored locally for free spaced review in Learn.
@immutable
class SpeedSpellingTroubleWord {
  final String word;
  final String ipa;
  final String rule;
  final String usageContext;

  const SpeedSpellingTroubleWord({
    required this.word,
    this.ipa = '',
    this.rule = '',
    this.usageContext = '',
  });

  factory SpeedSpellingTroubleWord.fromJson(Map<String, dynamic> json) {
    return SpeedSpellingTroubleWord(
      word: (json['word'] ?? '').toString().trim(),
      ipa: (json['ipa'] ?? '').toString(),
      rule: (json['rule'] ?? '').toString(),
      usageContext: (json['usageContext'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'word': word,
    'ipa': ipa,
    'rule': rule,
    'usageContext': usageContext,
  };
}

/// Zero-cost local persistence for Speed Spelling trouble words and
/// personal-best clear times using `SharedPreferences`.
class SpeedSpellingStatsStore {
  static const String _troubleWordsKey = 'speed_spelling_trouble_words_v1';
  static const String _bestTimePrefix = 'speed_spelling_best_ms_v1_';
  static const int _maxTroubleWords = 15;

  static String _identity(SpeedSpellingTroubleWord w) => w.word;
  static bool _isValid(SpeedSpellingTroubleWord w) => w.word.isNotEmpty;
  static Map<String, dynamic> _toJson(SpeedSpellingTroubleWord w) => w.toJson();

  Future<List<SpeedSpellingTroubleWord>> loadTroubleWords() {
    return EliteLocalProgressStore.loadEntries<SpeedSpellingTroubleWord>(
      _troubleWordsKey,
      SpeedSpellingTroubleWord.fromJson,
      where: _isValid,
    );
  }

  Future<void> recordTroubleWord(SpeedSpellingTroubleWord entry) {
    return EliteLocalProgressStore.upsertEntry<SpeedSpellingTroubleWord>(
      key: _troubleWordsKey,
      entry: entry,
      fromJson: SpeedSpellingTroubleWord.fromJson,
      toJson: _toJson,
      identityOf: _identity,
      where: _isValid,
      maxEntries: _maxTroubleWords,
    );
  }

  Future<void> clearTroubleWord(String word) {
    return EliteLocalProgressStore.removeEntry<SpeedSpellingTroubleWord>(
      key: _troubleWordsKey,
      identity: word,
      fromJson: SpeedSpellingTroubleWord.fromJson,
      toJson: _toJson,
      identityOf: _identity,
      where: _isValid,
    );
  }

  Future<int?> loadBestLevelTimeMs(int level) {
    return EliteLocalProgressStore.loadBestTimeMs('$_bestTimePrefix$level');
  }

  Future<({bool isNewRecord, int bestMs})> recordLevelClearTime(
    int level,
    int elapsedMs,
  ) {
    return EliteLocalProgressStore.recordBestTimeMs(
      '$_bestTimePrefix$level',
      elapsedMs,
    );
  }
}

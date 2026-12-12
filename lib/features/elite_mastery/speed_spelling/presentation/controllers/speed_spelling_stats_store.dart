import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
/// personal-best clear times using [SharedPreferences].
class SpeedSpellingStatsStore {
  static const String _troubleWordsKey = 'speed_spelling_trouble_words_v1';
  static const String _bestTimePrefix = 'speed_spelling_best_ms_v1_';
  static const int _maxTroubleWords = 15;

  Future<List<SpeedSpellingTroubleWord>> loadTroubleWords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_troubleWordsKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map>()
          .map(
            (e) =>
                SpeedSpellingTroubleWord.fromJson(Map<String, dynamic>.from(e)),
          )
          .where((item) => item.word.isNotEmpty)
          .toList();
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> recordTroubleWord(SpeedSpellingTroubleWord entry) async {
    final normalized = entry.word.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final current = await loadTroubleWords();
      final filtered = current
          .where((e) => e.word.toLowerCase() != normalized)
          .toList();
      final updated = [entry, ...filtered].take(_maxTroubleWords).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _troubleWordsKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> clearTroubleWord(String word) async {
    final normalized = word.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final current = await loadTroubleWords();
      final updated = current
          .where((e) => e.word.toLowerCase() != normalized)
          .toList();
      if (updated.length == current.length) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _troubleWordsKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<int?> loadBestLevelTimeMs(int level) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt('$_bestTimePrefix$level');
    } catch (_) {
      return null;
    }
  }

  Future<({bool isNewRecord, int bestMs})> recordLevelClearTime(
    int level,
    int elapsedMs,
  ) async {
    final safeMs = elapsedMs.clamp(100, 300000);
    try {
      final prefs = await SharedPreferences.getInstance();
      final prev = prefs.getInt('$_bestTimePrefix$level');
      if (prev == null || safeMs < prev) {
        await prefs.setInt('$_bestTimePrefix$level', safeMs);
        return (isNewRecord: true, bestMs: safeMs);
      }
      return (isNewRecord: false, bestMs: prev);
    } catch (_) {
      return (isNewRecord: false, bestMs: safeMs);
    }
  }
}

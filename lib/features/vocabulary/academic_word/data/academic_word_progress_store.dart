import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_json_prefs_helper.dart';

/// Persisted review metadata for an Academic Word the learner previously missed.
@immutable
class WeakAcademicWordRecord {
  final String word;
  final int level;
  final int missCount;
  final int nextReviewAtMs;

  const WeakAcademicWordRecord({
    required this.word,
    required this.level,
    required this.missCount,
    required this.nextReviewAtMs,
  });

  bool isDueAt(int nowMs) => nowMs >= nextReviewAtMs;

  Map<String, dynamic> toJson() => {
    'word': word,
    'level': level,
    'missCount': missCount,
    'nextReviewAtMs': nextReviewAtMs,
  };

  factory WeakAcademicWordRecord.fromJson(Map<String, dynamic> json) {
    return WeakAcademicWordRecord(
      word: (json['word'] ?? '').toString(),
      level: (json['level'] as num?)?.toInt() ?? 1,
      missCount: (json['missCount'] as num?)?.toInt() ?? 1,
      nextReviewAtMs: (json['nextReviewAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Proficiency rank tiers earned across sessions.
enum EditorialRank {
  deskIntern('Beginner', 0),
  juniorReviewer('Builder', 10),
  seniorEditor('Proficient', 30),
  chiefReferee('Master', 75);

  final String title;
  final int minClears;
  const EditorialRank(this.title, this.minClears);

  static EditorialRank forClears(int cleanClears) {
    if (cleanClears >= chiefReferee.minClears) return chiefReferee;
    if (cleanClears >= seniorEditor.minClears) return seniorEditor;
    if (cleanClears >= juniorReviewer.minClears) return juniorReviewer;
    return deskIntern;
  }
}

/// Persists cross-session Academic Word weak-word SRS targets & Editorial Rank.
class AcademicWordProgressStore {
  static const String _weakKey = 'academic_word_weak_srs_v1';
  static const String _clearsKey = 'academic_word_clean_clears_v1';
  static const String _bestStreakKey = 'academic_word_best_streak_v1';

  final Future<SharedPreferences> Function() _prefsProvider;

  final ValueNotifier<Map<String, WeakAcademicWordRecord>> weakWords =
      ValueNotifier(const {});
  final ValueNotifier<int> totalCleanClears = ValueNotifier(0);
  final ValueNotifier<int> bestStreak = ValueNotifier(0);

  AcademicWordProgressStore({Future<SharedPreferences> Function()? prefs})
    : _prefsProvider = prefs ?? SharedPreferences.getInstance;

  EditorialRank get rank => EditorialRank.forClears(totalCleanClears.value);

  bool isWeakWord(String word) {
    final key = word.trim().toLowerCase();
    if (key.isEmpty) return false;
    return weakWords.value.containsKey(key);
  }

  List<WeakAcademicWordRecord> dueWeakWords([int? nowMs]) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final list = weakWords.value.values.where((r) => r.isDueAt(now)).toList()
      ..sort((a, b) => b.missCount.compareTo(a.missCount));
    return list;
  }

  Future<void> load() async {
    try {
      final prefs = await _prefsProvider();
      totalCleanClears.value = prefs.getInt(_clearsKey) ?? 0;
      bestStreak.value = prefs.getInt(_bestStreakKey) ?? 0;
      final decoded = VocabularyJsonPrefsHelper.readJsonMap(prefs, _weakKey);
      if (decoded != null) {
        final parsed = <String, WeakAcademicWordRecord>{};
        decoded.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            parsed[k] = WeakAcademicWordRecord.fromJson(v);
          } else if (v is Map) {
            parsed[k] = WeakAcademicWordRecord.fromJson(
              Map<String, dynamic>.from(v),
            );
          }
        });
        weakWords.value = parsed;
      }
    } catch (_) {}
  }

  /// Records a missed word and schedules an SRS review interval (immediately due on next level if repeated).
  Future<void> recordMiss(String word, int level, {int? nowMs}) async {
    final key = word.trim().toLowerCase();
    if (key.isEmpty) return;
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final current = Map<String, WeakAcademicWordRecord>.from(weakWords.value);
    final prev = current[key];
    final nextCount = (prev?.missCount ?? 0) + 1;
    // Schedule 12h later on first miss, or immediate re-review on repeat misses.
    final delayMs = nextCount >= 2
        ? 0
        : const Duration(hours: 12).inMilliseconds;
    current[key] = WeakAcademicWordRecord(
      word: word.trim().toUpperCase(),
      level: level,
      missCount: nextCount,
      nextReviewAtMs: now + delayMs,
    );
    weakWords.value = current;
    await _saveWeakWords(current);
  }

  /// Clears a weak flag (or steps miss count down) and updates Editorial Rank + streak.
  Future<void> recordCleanVerdict(String word, int activeStreak) async {
    totalCleanClears.value = totalCleanClears.value + 1;
    if (activeStreak > bestStreak.value) {
      bestStreak.value = activeStreak;
    }

    final key = word.trim().toLowerCase();
    if (key.isNotEmpty && weakWords.value.containsKey(key)) {
      final current = Map<String, WeakAcademicWordRecord>.from(weakWords.value);
      final prev = current[key]!;
      if (prev.missCount <= 1) {
        current.remove(key);
      } else {
        current[key] = WeakAcademicWordRecord(
          word: prev.word,
          level: prev.level,
          missCount: prev.missCount - 1,
          nextReviewAtMs:
              DateTime.now().millisecondsSinceEpoch +
              const Duration(days: 3).inMilliseconds,
        );
      }
      weakWords.value = current;
      await _saveWeakWords(current);
    }

    try {
      final prefs = await _prefsProvider();
      await prefs.setInt(_clearsKey, totalCleanClears.value);
      await prefs.setInt(_bestStreakKey, bestStreak.value);
    } catch (_) {}
  }

  Future<void> _saveWeakWords(Map<String, WeakAcademicWordRecord> map) async {
    try {
      final prefs = await _prefsProvider();
      final encoded = jsonEncode(map.map((k, v) => MapEntry(k, v.toJson())));
      await prefs.setString(_weakKey, encoded);
    } catch (_) {}
  }

  void dispose() {
    weakWords.dispose();
    totalCleanClears.dispose();
    bestStreak.dispose();
  }
}

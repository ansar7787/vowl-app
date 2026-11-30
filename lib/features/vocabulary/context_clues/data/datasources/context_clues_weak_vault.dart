import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted weak context-clue word saved for spaced review.
@immutable
class WeakClueEntry {
  final String word;
  final String meaning;
  final String clueType;
  final int missCount;

  const WeakClueEntry({
    required this.word,
    required this.meaning,
    required this.clueType,
    this.missCount = 1,
  });

  String get normalizedKey => word.trim().toLowerCase();

  Map<String, dynamic> toJson() => {
    'word': word.trim(),
    'meaning': meaning.trim(),
    'clueType': clueType.trim(),
    'missCount': missCount,
  };

  factory WeakClueEntry.fromJson(Map<String, dynamic> json) => WeakClueEntry(
    word: json['word']?.toString().trim() ?? '',
    meaning: json['meaning']?.toString().trim() ?? '',
    clueType: json['clueType']?.toString().trim() ?? 'Context',
    missCount: (json['missCount'] as num?)?.toInt() ?? 1,
  );
}

/// Accuracy summary for one Context Clues inference strategy.
@immutable
class ClueTypeAccuracy {
  final String clueType;
  final int attempts;
  final int hits;

  const ClueTypeAccuracy({
    required this.clueType,
    required this.attempts,
    required this.hits,
  });

  double get rate => attempts == 0 ? 1.0 : hits / attempts;

  Map<String, dynamic> toJson() => {
    'clueType': clueType,
    'attempts': attempts,
    'hits': hits,
  };

  factory ClueTypeAccuracy.fromJson(Map<String, dynamic> json) =>
      ClueTypeAccuracy(
        clueType: json['clueType']?.toString() ?? 'Context',
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        hits: (json['hits'] as num?)?.toInt() ?? 0,
      );
}

/// Local persistence for Context Clues missed words and clue-strategy accuracy.
class ContextCluesWeakVault {
  static const String _entriesKey = 'vowl_cc_weak_entries_v1';
  static const String _statsKey = 'vowl_cc_clue_stats_v1';
  static const int _maxEntries = 30;

  final SharedPreferences? _injectedPrefs;

  const ContextCluesWeakVault({SharedPreferences? prefs})
    : _injectedPrefs = prefs;

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_injectedPrefs != null) return _injectedPrefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  static String formatClueType(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'contrast':
        return 'Contrast';
      case 'causeeffect':
      case 'cause_effect':
        return 'Cause & Effect';
      case 'example':
        return 'Example';
      case 'restatement':
        return 'Restatement';
      default:
        return raw.trim().isEmpty ? 'Context' : raw.trim();
    }
  }

  /// Summarizes the learner's strongest and weakest clue strategy in one line.
  static String? buildStrategyTip(List<ClueTypeAccuracy> stats) {
    if (stats.isEmpty) return null;
    final sorted = List<ClueTypeAccuracy>.from(stats)
      ..sort((a, b) => a.rate.compareTo(b.rate));
    final weakest = sorted.first;
    final strongest = sorted.last;
    if (sorted.length >= 2 && weakest.rate < strongest.rate) {
      return 'Strongest: ${strongest.clueType} (${(strongest.rate * 100).round()}%) • Practice: ${weakest.clueType} (${(weakest.rate * 100).round()}%)';
    }
    final pct = (weakest.rate * 100).round();
    if (pct < 75) {
      return 'Keep practicing ${weakest.clueType} clues ($pct%)';
    }
    return 'Great control on ${strongest.clueType} clues ($pct%)';
  }

  Future<List<WeakClueEntry>> loadWeakEntries() async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_entriesKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WeakClueEntry.fromJson)
          .where((e) => e.word.isNotEmpty)
          .toList();
      list.sort((a, b) => b.missCount.compareTo(a.missCount));
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<List<ClueTypeAccuracy>> loadClueStats() async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_statsKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ClueTypeAccuracy.fromJson)
          .where((s) => s.attempts > 0)
          .toList();
      list.sort((a, b) => a.rate.compareTo(b.rate));
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> recordAttempt({
    required String word,
    required String meaning,
    required String clueType,
    required bool isCorrect,
  }) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    final cleanWord = word.trim();
    final formattedType = formatClueType(clueType);

    // 1. Update clue-strategy accuracy stats
    final stats = List<ClueTypeAccuracy>.from(await loadClueStats());
    final statIdx = stats.indexWhere((s) => s.clueType == formattedType);
    if (statIdx != -1) {
      final old = stats[statIdx];
      stats[statIdx] = ClueTypeAccuracy(
        clueType: formattedType,
        attempts: old.attempts + 1,
        hits: old.hits + (isCorrect ? 1 : 0),
      );
    } else {
      stats.add(
        ClueTypeAccuracy(
          clueType: formattedType,
          attempts: 1,
          hits: isCorrect ? 1 : 0,
        ),
      );
    }
    await prefs.setString(
      _statsKey,
      jsonEncode(stats.map((s) => s.toJson()).toList()),
    );

    if (cleanWord.isEmpty) return;

    // 2. Update weak-word vault (add/increment on miss, decrement/graduate on solve)
    final entries = List<WeakClueEntry>.from(await loadWeakEntries());
    final key = cleanWord.toLowerCase();
    final idx = entries.indexWhere((e) => e.normalizedKey == key);
    if (isCorrect) {
      if (idx != -1) {
        final nextCount = entries[idx].missCount - 1;
        if (nextCount <= 0) {
          entries.removeAt(idx);
        } else {
          entries[idx] = WeakClueEntry(
            word: entries[idx].word,
            meaning: entries[idx].meaning,
            clueType: entries[idx].clueType,
            missCount: nextCount,
          );
        }
      }
    } else {
      if (idx != -1) {
        entries[idx] = WeakClueEntry(
          word: cleanWord,
          meaning: meaning.trim().isNotEmpty
              ? meaning.trim()
              : entries[idx].meaning,
          clueType: formattedType,
          missCount: entries[idx].missCount + 1,
        );
      } else {
        entries.insert(
          0,
          WeakClueEntry(
            word: cleanWord,
            meaning: meaning.trim(),
            clueType: formattedType,
            missCount: 1,
          ),
        );
        if (entries.length > _maxEntries) {
          entries.removeRange(_maxEntries, entries.length);
        }
      }
    }

    await prefs.setString(
      _entriesKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearVault() async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    await prefs.remove(_entriesKey);
    await prefs.remove(_statsKey);
  }
}

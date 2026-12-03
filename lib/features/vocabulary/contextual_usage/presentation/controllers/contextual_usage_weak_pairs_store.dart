import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable record of a word pair that a learner previously missed.
@immutable
class WeakPairEntry {
  final String pairKey;
  final List<String> wordPair;
  final String tip;
  final String exampleSentence;
  final int missCount;
  final int lastMissedMs;

  const WeakPairEntry({
    required this.pairKey,
    required this.wordPair,
    required this.tip,
    required this.exampleSentence,
    required this.missCount,
    required this.lastMissedMs,
  });

  String get displayPair => wordPair.join(' vs. ');

  Map<String, dynamic> toJson() => {
    'pairKey': pairKey,
    'wordPair': wordPair,
    'tip': tip,
    'exampleSentence': exampleSentence,
    'missCount': missCount,
    'lastMissedMs': lastMissedMs,
  };

  factory WeakPairEntry.fromJson(Map<String, dynamic> json) {
    return WeakPairEntry(
      pairKey: json['pairKey'] as String? ?? '',
      wordPair: (json['wordPair'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      tip: json['tip'] as String? ?? '',
      exampleSentence: json['exampleSentence'] as String? ?? '',
      missCount: (json['missCount'] as num?)?.toInt() ?? 1,
      lastMissedMs: (json['lastMissedMs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Offline spaced-review store tracking confusable pairs missed in Practice
/// or Mastery using [SharedPreferences].
class ContextualUsageWeakPairsStore {
  static const String prefsKey = 'contextual_usage_weak_pairs_v1';
  static const int _maxEntries = 15;

  final SharedPreferences? _prefs;

  const ContextualUsageWeakPairsStore({SharedPreferences? prefs})
    : _prefs = prefs;

  Future<SharedPreferences> _resolvePrefs() async =>
      _prefs ?? await SharedPreferences.getInstance();

  static void _sortEntries(List<WeakPairEntry> items) {
    items.sort((a, b) {
      final missCmp = b.missCount.compareTo(a.missCount);
      if (missCmp != 0) return missCmp;
      return b.lastMissedMs.compareTo(a.lastMissedMs);
    });
  }

  Future<List<WeakPairEntry>> loadWeakPairs() async {
    try {
      final prefs = await _resolvePrefs();
      final raw = prefs.getString(prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map>()
          .map((m) => WeakPairEntry.fromJson(Map<String, dynamic>.from(m)))
          .where((e) => e.pairKey.isNotEmpty && e.wordPair.isNotEmpty)
          .toList();
      _sortEntries(items);
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<List<WeakPairEntry>> recordMistake({
    required List<String> wordPair,
    required String tip,
    String exampleSentence = '',
    DateTime? now,
  }) async {
    final cleaned = wordPair
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList();
    if (cleaned.isEmpty) return loadWeakPairs();

    final key = cleaned.map((w) => w.toUpperCase()).join('|');
    final timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final current = List<WeakPairEntry>.from(await loadWeakPairs());

    final idx = current.indexWhere((e) => e.pairKey == key);
    if (idx != -1) {
      final prev = current[idx];
      current[idx] = WeakPairEntry(
        pairKey: key,
        wordPair: prev.wordPair,
        tip: tip.isNotEmpty ? tip : prev.tip,
        exampleSentence: exampleSentence.isNotEmpty
            ? exampleSentence
            : prev.exampleSentence,
        missCount: prev.missCount + 1,
        lastMissedMs: timestamp,
      );
    } else {
      current.add(
        WeakPairEntry(
          pairKey: key,
          wordPair: cleaned,
          tip: tip,
          exampleSentence: exampleSentence,
          missCount: 1,
          lastMissedMs: timestamp,
        ),
      );
    }

    _sortEntries(current);
    final trimmed = current.take(_maxEntries).toList();
    await _save(trimmed);
    return trimmed;
  }

  Future<List<WeakPairEntry>> markReviewed(String pairKey) async {
    final current = List<WeakPairEntry>.from(await loadWeakPairs());
    final idx = current.indexWhere((e) => e.pairKey == pairKey);
    if (idx == -1) return current;

    current.removeAt(idx);
    await _save(current);
    return current;
  }

  Future<void> _save(List<WeakPairEntry> entries) async {
    try {
      final prefs = await _resolvePrefs();
      await prefs.setString(
        prefsKey,
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}

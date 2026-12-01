import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Structured record for a missed collocation tracked for spaced review.
@immutable
class CollocationMistakeEntry {
  final String pair;
  final String? trap;
  final String family;
  final int streak;
  final int missedCount;

  const CollocationMistakeEntry({
    required this.pair,
    this.trap,
    this.family = 'word pairs',
    this.streak = 0,
    this.missedCount = 1,
  });

  CollocationMistakeEntry copyWith({
    String? pair,
    String? trap,
    String? family,
    int? streak,
    int? missedCount,
  }) {
    return CollocationMistakeEntry(
      pair: pair ?? this.pair,
      trap: trap ?? this.trap,
      family: family ?? this.family,
      streak: streak ?? this.streak,
      missedCount: missedCount ?? this.missedCount,
    );
  }

  String toStorageString() => jsonEncode({
    'pair': pair,
    if (trap != null && trap!.isNotEmpty) 'trap': trap,
    'family': family,
    'streak': streak,
    'missedCount': missedCount,
  });

  static CollocationMistakeEntry? fromStorageString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final pair = (decoded['pair'] ?? '').toString().trim();
          if (pair.isEmpty) return null;
          final trap = decoded['trap']?.toString().trim();
          final family = (decoded['family'] ?? '').toString().trim();
          return CollocationMistakeEntry(
            pair: pair,
            trap: (trap != null && trap.isNotEmpty) ? trap : null,
            family: family.isNotEmpty
                ? family
                : CollocationMistakeVault.inferPatternFamily(pair, trap),
            streak: (decoded['streak'] as num?)?.toInt() ?? 0,
            missedCount: (decoded['missedCount'] as num?)?.toInt() ?? 1,
          );
        }
      } catch (_) {}
    }
    return CollocationMistakeEntry(
      pair: trimmed,
      family: CollocationMistakeVault.inferPatternFamily(trimmed),
    );
  }
}

/// Zero-cost local SRS store tracking missed collocations and recurring patterns.
class CollocationMistakeVault {
  CollocationMistakeVault({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'collocations_tricky_pairs_v1';
  static const int maxStoredPairs = 20;
  static const int graduationStreak = 2;

  final Future<SharedPreferences> Function() _prefsProvider;

  /// Classifies a missed collocation into a simple pattern family for insights.
  static String inferPatternFamily(String pair, [String? trap]) {
    final text = '$pair ${trap ?? ''}'.toLowerCase();
    if (RegExp(r'\b(make|made|do|did|does)\b').hasMatch(text)) {
      return 'make vs do';
    }
    if (RegExp(
      r'\b(heavy|heavily|strong|strongly|big|dense|bitterly)\b',
    ).hasMatch(text)) {
      return 'intensifiers';
    }
    if (RegExp(
      r'\b(in cash|by card|in touch|on touch|at touch)\b',
    ).hasMatch(text)) {
      return 'prepositions';
    }
    if (RegExp(
      r'\b(take|took|get|got|catch|caught|miss|missed|lose|lost)\b',
    ).hasMatch(text)) {
      return 'verb choices';
    }
    return 'word pairs';
  }

  /// Returns the most common weak family when at least 2 active entries match it.
  static String? topWeakFamily(List<CollocationMistakeEntry> entries) {
    if (entries.length < 2) return null;
    final counts = <String, int>{};
    for (final entry in entries) {
      counts[entry.family] = (counts[entry.family] ?? 0) + 1;
    }
    String? bestFamily;
    int bestCount = 0;
    for (final e in counts.entries) {
      if (e.value >= 2 && e.value > bestCount) {
        bestFamily = e.key;
        bestCount = e.value;
      }
    }
    return bestFamily;
  }

  /// Loads structured tricky entries ordered most-recent first.
  Future<List<CollocationMistakeEntry>> loadEntries() async {
    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getStringList(storageKey) ?? const <String>[];
      final parsed = raw
          .map(CollocationMistakeEntry.fromStorageString)
          .whereType<CollocationMistakeEntry>()
          .toList();
      return List<CollocationMistakeEntry>.unmodifiable(parsed);
    } catch (_) {
      return const <CollocationMistakeEntry>[];
    }
  }

  /// Loads deduplicated tricky pair strings ordered most-recent first.
  Future<List<String>> loadTrickyPairs() async {
    final entries = await loadEntries();
    return List<String>.unmodifiable(entries.map((e) => e.pair));
  }

  /// Records a single missed collocation pair if non-empty.
  Future<void> recordMistake(String pair) => recordMistakes([pair]);

  /// Records a detailed mistake with optional confused word/phrase and family.
  Future<void> recordDetailedMistake({
    required String pair,
    String? wrongAttempt,
    String? family,
  }) async {
    final cleanPair = pair.trim();
    if (cleanPair.isEmpty) return;
    final cleanTrap = wrongAttempt?.trim();

    try {
      final prefs = await _prefsProvider();
      final entries = List<CollocationMistakeEntry>.from(
        (prefs.getStringList(storageKey) ?? const <String>[])
            .map(CollocationMistakeEntry.fromStorageString)
            .whereType<CollocationMistakeEntry>(),
      );
      final idx = entries.indexWhere(
        (e) => e.pair.toLowerCase() == cleanPair.toLowerCase(),
      );
      final prev = idx >= 0 ? entries.removeAt(idx) : null;
      final resolvedFamily =
          family ?? inferPatternFamily(cleanPair, cleanTrap ?? prev?.trap);
      entries.insert(
        0,
        CollocationMistakeEntry(
          pair: cleanPair,
          trap: (cleanTrap != null && cleanTrap.isNotEmpty)
              ? cleanTrap
              : prev?.trap,
          family: resolvedFamily,
          streak: 0,
          missedCount: (prev?.missedCount ?? 0) + 1,
        ),
      );
      if (entries.length > maxStoredPairs) {
        entries.removeRange(maxStoredPairs, entries.length);
      }
      await prefs.setStringList(
        storageKey,
        entries.map((e) => e.toStorageString()).toList(),
      );
    } catch (_) {}
  }

  /// Records multiple missed collocation pairs without duplicates, capping size.
  Future<void> recordMistakes(Iterable<String> pairs) async {
    for (final p in pairs) {
      if (p.trim().isNotEmpty) {
        await recordDetailedMistake(pair: p);
      }
    }
  }

  /// Increments clean-recall streak for [pair], graduating at [graduationStreak].
  Future<void> recordCleanRecall(String pair) async {
    final target = pair.trim().toLowerCase();
    if (target.isEmpty) return;

    try {
      final prefs = await _prefsProvider();
      final entries = List<CollocationMistakeEntry>.from(
        (prefs.getStringList(storageKey) ?? const <String>[])
            .map(CollocationMistakeEntry.fromStorageString)
            .whereType<CollocationMistakeEntry>(),
      );
      final idx = entries.indexWhere((e) => e.pair.toLowerCase() == target);
      if (idx < 0) return;

      final nextStreak = entries[idx].streak + 1;
      if (nextStreak >= graduationStreak) {
        entries.removeAt(idx);
      } else {
        entries[idx] = entries[idx].copyWith(streak: nextStreak);
      }
      await prefs.setStringList(
        storageKey,
        entries.map((e) => e.toStorageString()).toList(),
      );
    } catch (_) {}
  }

  /// Removes a reviewed or dismissed pair and returns remaining entries.
  Future<List<CollocationMistakeEntry>> clearEntry(String pair) async {
    final target = pair.trim().toLowerCase();
    try {
      final prefs = await _prefsProvider();
      final entries = List<CollocationMistakeEntry>.from(
        (prefs.getStringList(storageKey) ?? const <String>[])
            .map(CollocationMistakeEntry.fromStorageString)
            .whereType<CollocationMistakeEntry>(),
      );
      entries.removeWhere((item) => item.pair.toLowerCase() == target);
      await prefs.setStringList(
        storageKey,
        entries.map((e) => e.toStorageString()).toList(),
      );
      return List<CollocationMistakeEntry>.unmodifiable(entries);
    } catch (_) {
      return const <CollocationMistakeEntry>[];
    }
  }

  /// Removes a reviewed or dismissed pair and returns remaining pair strings.
  Future<List<String>> clearPair(String pair) async {
    final remaining = await clearEntry(pair);
    return List<String>.unmodifiable(remaining.map((e) => e.pair));
  }
}

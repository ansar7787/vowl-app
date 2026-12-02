import 'dart:convert';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted tricky phrasal verb entry for local mistake review.
@immutable
class TrickyVerbEntry {
  final String phrase;
  final String clue;
  final String example;
  final int level;
  final int misses;

  const TrickyVerbEntry({
    required this.phrase,
    required this.clue,
    required this.example,
    required this.level,
    required this.misses,
  });

  factory TrickyVerbEntry.fromJson(Map<String, dynamic> json) =>
      TrickyVerbEntry(
        phrase: (json['phrase'] ?? '').toString(),
        clue: (json['clue'] ?? '').toString(),
        example: (json['example'] ?? '').toString(),
        level: (json['level'] as num?)?.toInt() ?? 1,
        misses: (json['misses'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
    'phrase': phrase,
    'clue': clue,
    'example': example,
    'level': level,
    'misses': misses,
  };
}

/// Lightweight local store tracking missed/hinted phrasal verbs via SharedPreferences.
class PhrasalVerbsVaultStore {
  static const String _storageKey = 'pv_tricky_vault_v1';
  static const int _maxEntries = 12;

  const PhrasalVerbsVaultStore();

  Future<List<TrickyVerbEntry>> loadEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TrickyVerbEntry.fromJson)
          .where((e) => e.phrase.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<TrickyVerbEntry>> recordTrickyVerb({
    required String phrase,
    required String clue,
    required String example,
    required int level,
  }) async {
    final normalized = phrase.trim().toUpperCase();
    if (normalized.isEmpty) return loadEntries();

    final current = await loadEntries();
    final idx = current.indexWhere((e) => e.phrase.toUpperCase() == normalized);
    final updated = List<TrickyVerbEntry>.from(current);

    if (idx >= 0) {
      final prev = updated.removeAt(idx);
      updated.insert(
        0,
        TrickyVerbEntry(
          phrase: normalized,
          clue: clue.isNotEmpty ? clue : prev.clue,
          example: example.isNotEmpty ? example : prev.example,
          level: level,
          misses: prev.misses + 1,
        ),
      );
    } else {
      updated.insert(
        0,
        TrickyVerbEntry(
          phrase: normalized,
          clue: clue,
          example: example,
          level: level,
          misses: 1,
        ),
      );
    }

    if (updated.length > _maxEntries) {
      updated.removeRange(_maxEntries, updated.length);
    }
    await _save(updated);
    return updated;
  }

  Future<List<TrickyVerbEntry>> markMastered(String phrase) async {
    final normalized = phrase.trim().toUpperCase();
    final current = await loadEntries();
    final updated = current
        .where((e) => e.phrase.toUpperCase() != normalized)
        .toList();
    await _save(updated);
    return updated;
  }

  Future<void> _save(List<TrickyVerbEntry> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}

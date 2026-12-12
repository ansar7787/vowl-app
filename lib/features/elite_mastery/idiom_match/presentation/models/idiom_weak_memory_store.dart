import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Compact local record of an idiom the learner missed or struggled with.
@immutable
class WeakIdiomEntry {
  final String idiom;
  final String sentence;
  final String note;
  final int fromLevel;

  const WeakIdiomEntry({
    required this.idiom,
    required this.sentence,
    required this.note,
    required this.fromLevel,
  });

  Map<String, dynamic> toJson() => {
    'idiom': idiom,
    'sentence': sentence,
    'note': note,
    'fromLevel': fromLevel,
  };

  factory WeakIdiomEntry.fromJson(Map<String, dynamic> json) {
    return WeakIdiomEntry(
      idiom: json['idiom']?.toString() ?? '',
      sentence: json['sentence']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      fromLevel: (json['fromLevel'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Zero-cost cross-session store remembering missed idioms in [SharedPreferences].
class IdiomWeakMemoryStore {
  IdiomWeakMemoryStore._();

  static const String _prefsKey = 'idiom_match_weak_idioms_v1';
  static const int _maxStored = 8;

  static Future<List<WeakIdiomEntry>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => WeakIdiomEntry.fromJson(Map<String, dynamic>.from(m)))
          .where((e) => e.idiom.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> recordWeak(WeakIdiomEntry entry) async {
    final normalized = entry.idiom.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final existing = await loadAll();
      final updated = <WeakIdiomEntry>[
        entry,
        for (final item in existing)
          if (item.idiom.trim().toLowerCase() != normalized) item,
      ];
      final capped = updated.take(_maxStored).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(capped.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<void> markMastered(String idiom) async {
    final normalized = idiom.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final existing = await loadAll();
      final filtered = existing
          .where((e) => e.idiom.trim().toLowerCase() != normalized)
          .toList();
      if (filtered.length == existing.length) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(filtered.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Picks the most recent weak idiom not duplicated inside [excludeIdioms].
  static Future<WeakIdiomEntry?> pickNextReview({
    required Set<String> excludeIdioms,
  }) async {
    final lowerExcluded = excludeIdioms
        .map((e) => e.trim().toLowerCase())
        .toSet();
    final items = await loadAll();
    for (final item in items) {
      if (!lowerExcluded.contains(item.idiom.trim().toLowerCase())) {
        return item;
      }
    }
    return null;
  }
}

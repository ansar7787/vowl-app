import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/services/json_prefs_helper.dart';

/// Shared zero-cost [SharedPreferences] persistence helpers for Elite Mastery
/// personal-best times and capped review/trouble-item lists.
///
/// Built on top of [JsonPrefsHelper] so Vocabulary and Elite Mastery share one
/// defensive JSON persistence layer while keeping each game's exact prefs keys.
class EliteLocalProgressStore {
  EliteLocalProgressStore._();

  /// Reads a stored personal-best duration in milliseconds at [key],
  /// returning `null` if missing or non-positive when [requirePositive] is true.
  static Future<int?> loadBestTimeMs(
    String key, {
    bool requirePositive = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(key);
      if (saved == null) return null;
      if (requirePositive && saved <= 0) return null;
      return saved;
    } catch (_) {
      return null;
    }
  }

  /// Writes [elapsedMs] directly to [key] when it beats any previous record.
  static Future<({bool isNewRecord, int bestMs})> recordBestTimeMs(
    String key,
    int elapsedMs, {
    int minMs = 100,
    int maxMs = 300000,
  }) async {
    final safeMs = elapsedMs.clamp(minMs, maxMs);
    try {
      final prefs = await SharedPreferences.getInstance();
      final prev = prefs.getInt(key);
      if (prev == null || safeMs < prev) {
        await prefs.setInt(key, safeMs);
        return (isNewRecord: true, bestMs: safeMs);
      }
      return (isNewRecord: false, bestMs: prev);
    } catch (_) {
      return (isNewRecord: false, bestMs: safeMs);
    }
  }

  /// Persists [elapsedMs] at [key] unconditionally.
  static Future<void> saveBestTimeMs(String key, int elapsedMs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, elapsedMs);
    } catch (_) {}
  }

  /// Loads and decodes a list of typed entries stored as a JSON string array.
  static Future<List<T>> loadEntries<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson, {
    bool Function(T item)? where,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawMaps = JsonPrefsHelper.readJsonStringArray(prefs, key);
      final parsed = <T>[];
      for (final map in rawMaps) {
        try {
          final item = fromJson(map);
          if (where == null || where(item)) {
            parsed.add(item);
          }
        } catch (_) {}
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  /// Inserts or moves [entry] to the front of the deduplicated list at [key],
  /// capped to [maxEntries].
  static Future<void> upsertEntry<T>({
    required String key,
    required T entry,
    required T Function(Map<String, dynamic> json) fromJson,
    required Map<String, dynamic> Function(T item) toJson,
    required String Function(T item) identityOf,
    bool Function(T item)? where,
    required int maxEntries,
  }) async {
    final normalized = identityOf(entry).trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final existing = await loadEntries<T>(key, fromJson, where: where);
      final updated = <T>[
        entry,
        for (final item in existing)
          if (identityOf(item).trim().toLowerCase() != normalized) item,
      ];
      final capped = updated.take(maxEntries).toList();
      final prefs = await SharedPreferences.getInstance();
      await JsonPrefsHelper.writeJsonStringArray(
        prefs,
        key,
        capped.map(toJson).toList(),
      );
    } catch (_) {}
  }

  /// Removes any stored entry matching [identity] (case-insensitive) from [key].
  static Future<void> removeEntry<T>({
    required String key,
    required String identity,
    required T Function(Map<String, dynamic> json) fromJson,
    required Map<String, dynamic> Function(T item) toJson,
    required String Function(T item) identityOf,
    bool Function(T item)? where,
  }) async {
    final normalized = identity.trim().toLowerCase();
    if (normalized.isEmpty) return;
    try {
      final existing = await loadEntries<T>(key, fromJson, where: where);
      final filtered = existing
          .where((item) => identityOf(item).trim().toLowerCase() != normalized)
          .toList();
      if (filtered.length == existing.length) return;
      final prefs = await SharedPreferences.getInstance();
      await JsonPrefsHelper.writeJsonStringArray(
        prefs,
        key,
        filtered.map(toJson).toList(),
      );
    } catch (_) {}
  }
}

import 'package:flutter/foundation.dart';
import 'package:vowl/features/elite_mastery/data/services/elite_local_progress_store.dart';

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

/// Zero-cost cross-session store remembering missed idioms in `SharedPreferences`.
class IdiomWeakMemoryStore {
  IdiomWeakMemoryStore._();

  static const String _prefsKey = 'idiom_match_weak_idioms_v1';
  static const int _maxStored = 8;

  static String _identity(WeakIdiomEntry e) => e.idiom;
  static bool _isValid(WeakIdiomEntry e) => e.idiom.trim().isNotEmpty;
  static Map<String, dynamic> _toJson(WeakIdiomEntry e) => e.toJson();

  static Future<List<WeakIdiomEntry>> loadAll() {
    return EliteLocalProgressStore.loadEntries<WeakIdiomEntry>(
      _prefsKey,
      WeakIdiomEntry.fromJson,
      where: _isValid,
    );
  }

  static Future<void> recordWeak(WeakIdiomEntry entry) {
    return EliteLocalProgressStore.upsertEntry<WeakIdiomEntry>(
      key: _prefsKey,
      entry: entry,
      fromJson: WeakIdiomEntry.fromJson,
      toJson: _toJson,
      identityOf: _identity,
      where: _isValid,
      maxEntries: _maxStored,
    );
  }

  static Future<void> markMastered(String idiom) {
    return EliteLocalProgressStore.removeEntry<WeakIdiomEntry>(
      key: _prefsKey,
      identity: idiom,
      fromJson: WeakIdiomEntry.fromJson,
      toJson: _toJson,
      identityOf: _identity,
      where: _isValid,
    );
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

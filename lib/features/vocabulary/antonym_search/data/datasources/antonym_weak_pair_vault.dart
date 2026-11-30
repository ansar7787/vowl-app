import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted record of an opposite word pair that the learner missed recently.
@immutable
class WeakOppositeEntry {
  final String left;
  final String right;
  final int missCount;

  const WeakOppositeEntry({
    required this.left,
    required this.right,
    this.missCount = 1,
  });

  String get normalizedKey {
    final sorted = [left.trim().toUpperCase(), right.trim().toUpperCase()]
      ..sort();
    return '${sorted[0]}|${sorted[1]}';
  }

  Map<String, dynamic> toJson() => {
    'left': left.trim().toUpperCase(),
    'right': right.trim().toUpperCase(),
    'missCount': missCount,
  };

  factory WeakOppositeEntry.fromJson(Map<String, dynamic> json) =>
      WeakOppositeEntry(
        left: (json['left'] as String? ?? '').trim().toUpperCase(),
        right: (json['right'] as String? ?? '').trim().toUpperCase(),
        missCount: (json['missCount'] as num?)?.toInt() ?? 1,
      );
}

/// Persistent Weak-Pair "Mistake Vault" repository backed by [SharedPreferences].
class AntonymWeakPairVault {
  static const String _storageKey = 'vowl_antonym_weak_pair_vault_v1';
  static const int _maxVaultSize = 24;

  final SharedPreferences? _injectedPrefs;

  const AntonymWeakPairVault({SharedPreferences? prefs})
    : _injectedPrefs = prefs;

  Future<SharedPreferences?> _resolvePrefs() async {
    if (_injectedPrefs != null) return _injectedPrefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  /// Loads saved weak opposite pairs ordered by highest miss count first.
  Future<List<WeakOppositeEntry>> loadWeakPairs() async {
    final prefs = await _resolvePrefs();
    final raw = prefs?.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map(WeakOppositeEntry.fromJson)
          .where((e) => e.left.isNotEmpty && e.right.isNotEmpty)
          .toList();
      list.sort((a, b) => b.missCount.compareTo(a.missCount));
      return list;
    } catch (_) {
      return const [];
    }
  }

  /// Records a missed opposite pair in the vault and returns updated list.
  Future<List<WeakOppositeEntry>> recordMissedPair(
    String left,
    String right,
  ) async {
    final l = left.trim().toUpperCase();
    final r = right.trim().toUpperCase();
    if (l.isEmpty || r.isEmpty || l == r) return loadWeakPairs();

    final current = List<WeakOppositeEntry>.from(await loadWeakPairs());
    final candidate = WeakOppositeEntry(left: l, right: r);
    final idx = current.indexWhere(
      (e) => e.normalizedKey == candidate.normalizedKey,
    );
    if (idx != -1) {
      final existing = current[idx];
      current[idx] = WeakOppositeEntry(
        left: existing.left,
        right: existing.right,
        missCount: existing.missCount + 1,
      );
    } else {
      current.insert(0, candidate);
    }

    current.sort((a, b) => b.missCount.compareTo(a.missCount));
    final trimmed = current.take(_maxVaultSize).toList();
    await _saveAll(trimmed);
    return trimmed;
  }

  /// Decrements or removes a resolved pair once matched cleanly in Mastery.
  Future<List<WeakOppositeEntry>> markPairMastered(
    String left,
    String right,
  ) async {
    final l = left.trim().toUpperCase();
    final r = right.trim().toUpperCase();
    if (l.isEmpty || r.isEmpty) return loadWeakPairs();

    final current = List<WeakOppositeEntry>.from(await loadWeakPairs());
    final targetKey = WeakOppositeEntry(left: l, right: r).normalizedKey;
    final idx = current.indexWhere((e) => e.normalizedKey == targetKey);
    if (idx == -1) return current;

    final existing = current[idx];
    if (existing.missCount <= 1) {
      current.removeAt(idx);
    } else {
      current[idx] = WeakOppositeEntry(
        left: existing.left,
        right: existing.right,
        missCount: existing.missCount - 1,
      );
    }
    await _saveAll(current);
    return current;
  }

  /// Removes a pair directly from the Mistake Vault UI sheet.
  Future<List<WeakOppositeEntry>> removePair(String left, String right) async {
    final current = List<WeakOppositeEntry>.from(await loadWeakPairs());
    final targetKey = WeakOppositeEntry(left: left, right: right).normalizedKey;
    current.removeWhere((e) => e.normalizedKey == targetKey);
    await _saveAll(current);
    return current;
  }

  Future<void> _saveAll(List<WeakOppositeEntry> entries) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) return;
    await prefs.setString(
      _storageKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }
}

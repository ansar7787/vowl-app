import 'package:shared_preferences/shared_preferences.dart';

/// Zero-cost local store tracking collocations the learner missed recently.
///
/// Surfaces weak pairs in Learn phase as a gentle refresher without altering
/// shared mastery or progression state.
class CollocationMistakeVault {
  CollocationMistakeVault({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'collocations_tricky_pairs_v1';
  static const int maxStoredPairs = 20;

  final Future<SharedPreferences> Function() _prefsProvider;

  /// Loads deduplicated tricky pairs ordered most-recent first.
  Future<List<String>> loadTrickyPairs() async {
    try {
      final prefs = await _prefsProvider();
      return List<String>.unmodifiable(
        prefs.getStringList(storageKey) ?? const <String>[],
      );
    } catch (_) {
      return const <String>[];
    }
  }

  /// Records a single missed collocation pair if non-empty.
  Future<void> recordMistake(String pair) => recordMistakes([pair]);

  /// Records multiple missed collocation pairs without duplicates, capping size.
  Future<void> recordMistakes(Iterable<String> pairs) async {
    final normalized = pairs
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (normalized.isEmpty) return;

    try {
      final prefs = await _prefsProvider();
      final existing = List<String>.from(prefs.getStringList(storageKey) ?? []);
      for (final pair in normalized) {
        existing.removeWhere(
          (item) => item.toLowerCase() == pair.toLowerCase(),
        );
        existing.insert(0, pair);
      }
      if (existing.length > maxStoredPairs) {
        existing.removeRange(maxStoredPairs, existing.length);
      }
      await prefs.setStringList(storageKey, existing);
    } catch (_) {
      // Non-fatal in headless tests or restricted storage environments.
    }
  }

  /// Removes a reviewed or dismissed pair from the local tricky list.
  Future<List<String>> clearPair(String pair) async {
    final target = pair.trim().toLowerCase();
    try {
      final prefs = await _prefsProvider();
      final existing = List<String>.from(prefs.getStringList(storageKey) ?? []);
      existing.removeWhere((item) => item.toLowerCase() == target);
      await prefs.setStringList(storageKey, existing);
      return List<String>.unmodifiable(existing);
    } catch (_) {
      return const <String>[];
    }
  }
}

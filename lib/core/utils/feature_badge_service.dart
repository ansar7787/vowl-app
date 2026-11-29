import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tracks passive "New" discovery badges shown in Settings until the user
/// opens the corresponding customization setting once.
class FeatureBadgeService {
  FeatureBadgeService._();

  /// SharedPreferences key storing the list of seen feature keys.
  static const String prefsKeySeenBadges = 'vowl_seen_feature_badges';

  /// Feature badge key for pronunciation voice preset selection.
  static const String voicePreset = 'pronunciation_voice';

  /// Feature badge key for 58-language game hint translation selection.
  static const String translationLanguage = 'translation_language';

  static final Set<String> _seenFeatures = <String>{};

  /// Notifies listeners when a feature badge transitions from new to seen.
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  /// Loads seen feature keys from persistent storage during app boot.
  static Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(prefsKeySeenBadges) ?? const <String>[];
      _seenFeatures
        ..clear()
        ..addAll(list);
      version.value++;
    } catch (_) {}
  }

  /// Returns `true` if [featureKey] has not yet been opened by the user.
  static bool isNewCached(String featureKey) {
    return !_seenFeatures.contains(featureKey);
  }

  /// Marks [featureKey] as seen and notifies UI listeners immediately.
  static Future<void> markSeen(String featureKey) async {
    if (_seenFeatures.contains(featureKey)) return;
    _seenFeatures.add(featureKey);
    version.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(prefsKeySeenBadges, _seenFeatures.toList());
    } catch (_) {}
  }

  /// Clears seen feature badges (intended for unit/widget tests).
  static Future<void> resetAll() async {
    _seenFeatures.clear();
    version.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(prefsKeySeenBadges);
    } catch (_) {}
  }
}

import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';

/// Tracks one-time contextual voice customization discovery after a user's
/// first completed speaking or accent training game.
class VoiceDiscoveryService {
  VoiceDiscoveryService._();

  /// SharedPreferences key persisting whether the discovery prompt was shown.
  static const String prefsKeyHasSeenVoiceDiscovery =
      'has_seen_voice_discovery';

  static bool _cachedHasSeen = false;

  /// Returns `true` if the voice discovery prompt has already been shown.
  static bool get hasSeenCached => _cachedHasSeen;

  /// Synchronously updates the in-memory discovery cache.
  static void refreshCacheFromValue(bool value) {
    _cachedHasSeen = value;
  }

  /// Loads the persisted discovery flag into memory at app startup.
  static Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedHasSeen =
          prefs.getBool(prefsKeyHasSeenVoiceDiscovery) ?? false;
    } catch (_) {
      _cachedHasSeen = false;
    }
  }

  /// Marks the voice discovery prompt as seen so it is never shown again.
  static Future<void> markSeen() async {
    _cachedHasSeen = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeyHasSeenVoiceDiscovery, true);
    } catch (_) {}
  }

  /// Resets discovery state for testing or developer tools.
  static Future<void> reset() async {
    _cachedHasSeen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(prefsKeyHasSeenVoiceDiscovery);
    } catch (_) {}
  }

  /// Returns `true` when [gameType] belongs to a spoken/pronunciation category
  /// where the user has directly heard TTS voice feedback.
  static bool isVoiceFocusedGame(String? gameType) {
    if (gameType == null || gameType.isEmpty) return false;
    final category = QuestRegistry.gameToCategory[gameType];
    return category == 'speaking' ||
        category == 'accent' ||
        category == 'roleplay' ||
        gameType == 'accentShadowing';
  }

  /// Returns `true` if the one-time discovery card should be offered after
  /// completing [gameType].
  static bool shouldPromptForGameType(String? gameType) {
    return !_cachedHasSeen && isVoiceFocusedGame(gameType);
  }
}

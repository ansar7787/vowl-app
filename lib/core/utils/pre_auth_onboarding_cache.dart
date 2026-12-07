import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Synchronous memory-cached persistence for the pre-auth prologue
/// (`WelcomeSetup` -> `EggChallenge` -> `Hatching` -> `SignUp`).
///
/// Mirrors [OnboardingService] and [WelcomeSetupService] so [AppRouter]
/// evaluates redirects deterministically with zero async latency and zero
/// pre-auth Firebase calls.
class PreAuthOnboardingCache {
  PreAuthOnboardingCache._();

  static const String prefsKeyNickname = 'pre_auth_user_nickname';
  static const String prefsKeyEggChallengeDone = 'pre_auth_egg_challenge_done';
  static const String prefsKeySkillTier = 'pre_auth_skill_tier';
  static const String prefsKeyPlacementScore = 'pre_auth_placement_score';
  static const String prefsKeyMatchedMascotId = 'pre_auth_matched_mascot_id';
  static const String prefsKeyBuddyNickname = 'pre_auth_buddy_nickname';
  static const String prefsKeyStarterCoins = 'pre_auth_starter_coins';
  static const String prefsKeyWasSkipped = 'pre_auth_was_skipped';
  static const String prefsKeyHatchingDone = 'pre_auth_hatching_done';

  static String? _userNickname;
  static bool _eggChallengeDone = false;
  static SkillTier? _skillTier;
  static int? _placementScore;
  static String? _matchedMascotId;
  static String? _buddyNickname;
  static int _starterCoins = 0;
  static bool _wasSkipped = false;
  static bool _hatchingDone = false;
  static bool _hatchingSyncedInSession = false;

  /// Optional nickname entered during Welcome Setup before Sign Up.
  static String? get userNicknameCached => _userNickname;

  /// Whether the Egg-Crack mini-game (or level-pick skip) finished.
  static bool get hasCompletedEggChallengeCached => _eggChallengeDone;

  /// Whether the Egg Hatching reveal finished.
  static bool get hasCompletedHatchingCached => _hatchingDone;

  /// Whether hatching was either completed locally or already synced to a newly
  /// created account during the current app session.
  static bool get hasCompletedOrSyncedHatching =>
      _hatchingDone || _hatchingSyncedInSession;

  /// Discovered or selected skill tier, if any.
  static SkillTier? get skillTierCached => _skillTier;

  /// Silent placement fluency score (`0..100`), if evaluated.
  static int? get placementScoreCached => _placementScore;

  /// Matched starter mascot key (`'vowl_prime'`, `'crystal_swan'`, `'neon_parrot'`).
  static String? get matchedMascotIdCached => _matchedMascotId;

  /// Optional custom nickname given by the user to their hatched buddy.
  static String? get buddyNicknameCached => _buddyNickname;

  /// Starter coin gift queued for initial account provisioning (`<= 250`).
  static int get starterCoinsCached => _starterCoins;

  /// Whether the user skipped the mini-game via the quick tier sheet.
  static bool get wasSkippedCached => _wasSkipped;

  /// Whether any pre-auth prologue result is currently waiting to sync.
  static bool get hasPendingSyncData =>
      _eggChallengeDone || _hatchingDone || _skillTier != null;

  /// Pre-loads all pre-auth prologue state into memory at app startup.
  static Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userNickname = _normalizeOptional(prefs.getString(prefsKeyNickname));
      _eggChallengeDone = prefs.getBool(prefsKeyEggChallengeDone) ?? false;
      _skillTier = SkillTier.tryParse(prefs.getString(prefsKeySkillTier));
      _placementScore = prefs.getInt(prefsKeyPlacementScore);
      final rawMascot = _normalizeOptional(
        prefs.getString(prefsKeyMatchedMascotId),
      );
      _matchedMascotId = rawMascot != null
          ? VowlAssets.resolveMascotKey(rawMascot)
          : null;
      _buddyNickname = _normalizeOptional(
        prefs.getString(prefsKeyBuddyNickname),
      );
      _starterCoins = (prefs.getInt(prefsKeyStarterCoins) ?? 0).clamp(0, 250);
      _wasSkipped = prefs.getBool(prefsKeyWasSkipped) ?? false;
      _hatchingDone = prefs.getBool(prefsKeyHatchingDone) ?? false;
    } catch (_) {
      _resetMemory();
    }
  }

  /// Saves (or clears) the optional pre-auth user nickname from Welcome Setup.
  static Future<void> saveUserNickname(String? nickname) async {
    final cleaned = _normalizeOptional(nickname);
    _userNickname = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cleaned == null) {
        await prefs.remove(prefsKeyNickname);
      } else {
        await prefs.setString(prefsKeyNickname, cleaned);
      }
    } catch (_) {}
  }

  /// Saves the [PlacementResult] and marks the Egg-Crack challenge complete.
  static Future<void> savePlacementResult(PlacementResult result) async {
    final safeMascot = VowlAssets.resolveMascotKey(result.matchedMascotId);
    final safeCoins = result.starterCoins.clamp(0, 250);
    _eggChallengeDone = true;
    _skillTier = result.tier;
    _placementScore = result.score;
    _matchedMascotId = safeMascot;
    _starterCoins = safeCoins;
    _wasSkipped = result.wasSkipped;

    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setBool(prefsKeyEggChallengeDone, true),
        prefs.setString(prefsKeySkillTier, result.tier.id),
        prefs.setInt(prefsKeyPlacementScore, result.score),
        prefs.setString(prefsKeyMatchedMascotId, safeMascot),
        prefs.setInt(prefsKeyStarterCoins, safeCoins),
        prefs.setBool(prefsKeyWasSkipped, result.wasSkipped),
      ]);
    } catch (_) {}
  }

  /// Saves (or clears) a custom buddy nickname chosen on HatchingPage.
  static Future<void> saveBuddyNickname(String? nickname) async {
    final cleaned = _normalizeOptional(nickname);
    _buddyNickname = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cleaned == null) {
        await prefs.remove(prefsKeyBuddyNickname);
      } else {
        await prefs.setString(prefsKeyBuddyNickname, cleaned);
      }
    } catch (_) {}
  }

  /// Marks the Egg Hatching reveal as completed.
  static Future<void> markHatchingCompleted() async {
    _hatchingDone = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeyHatchingDone, true);
    } catch (_) {}
  }

  /// Clears all pre-auth prologue data (after Firestore sync or logout/delete).
  ///
  /// When [markSyncedIfHatched] is `true`, preserves the in-session completion
  /// bit so post-OAuth navigation does not replay pre-auth steps that were just
  /// provisioned into the new account.
  static Future<void> clear({bool markSyncedIfHatched = false}) async {
    final wasHatched = _hatchingDone;
    _resetMemory();
    if (markSyncedIfHatched && wasHatched) {
      _hatchingSyncedInSession = true;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(prefsKeyNickname),
        prefs.remove(prefsKeyEggChallengeDone),
        prefs.remove(prefsKeySkillTier),
        prefs.remove(prefsKeyPlacementScore),
        prefs.remove(prefsKeyMatchedMascotId),
        prefs.remove(prefsKeyBuddyNickname),
        prefs.remove(prefsKeyStarterCoins),
        prefs.remove(prefsKeyWasSkipped),
        prefs.remove(prefsKeyHatchingDone),
      ]);
    } catch (_) {}
  }

  static void _resetMemory() {
    _userNickname = null;
    _eggChallengeDone = false;
    _skillTier = null;
    _placementScore = null;
    _matchedMascotId = null;
    _buddyNickname = null;
    _starterCoins = 0;
    _wasSkipped = false;
    _hatchingDone = false;
    _hatchingSyncedInSession = false;
  }

  static String? _normalizeOptional(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > 30 ? trimmed.substring(0, 30) : trimmed;
  }
}

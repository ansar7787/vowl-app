import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';

// ---------------------------------------------------------------------------
// Sentinel for nullable copyWith fields
// ---------------------------------------------------------------------------

/// Private sentinel used to distinguish "caller did not pass this argument"
/// from an explicit [null] in [UserEntity.copyWith].
///
/// This enables callers to clear nullable fields:
/// ```dart
/// entity.copyWith(doubleXPExpiry: null); // clears the expiry
/// entity.copyWith();                     // preserves existing expiry
/// ```
const _absent = _Absent();

@immutable
final class _Absent {
  const _Absent();
}

// ---------------------------------------------------------------------------
// UserEntity
// ---------------------------------------------------------------------------

/// Central domain entity representing a user session in the Vowl ecosystem.
///
/// ### Equality
/// Implements deep collection equality via static [_mapEq], [_listEq], and
/// [_deepEq] constants — allocated once, not per comparison call — preventing
/// redundant UI re-renders in BLoCs when collection content is unchanged.
///
/// ### copyWith & nullable fields
/// All nullable fields accept an explicit `null` to clear their value:
/// ```dart
/// user.copyWith(premiumExpiryDate: null); // removes expiry
/// user.copyWith(coins: 500);              // updates coins, keeps everything else
/// ```
@immutable
class UserEntity {
  // Static equality helpers — const, allocated once per class, not per call.
  static const _mapEq = MapEquality<dynamic, dynamic>();
  static const _listEq = ListEquality<dynamic>();
  static const _deepEq = DeepCollectionEquality();

  /// Unique Firebase authentication identifier.
  final String id;

  /// User's email address.
  final String email;

  /// Optional display name.
  final String? displayName;

  /// Optional avatar URL.
  final String? photoUrl;

  /// Cloud Messaging device registration token.
  final String? fcmToken;

  /// Available coin balance.
  final int coins;

  /// Lifetime accumulated experience points.
  final int totalExp;

  /// Whether the user possesses administrative privileges.
  final bool isAdmin;

  /// Current active daily login streak in days.
  final int currentStreak;

  /// Streak value prior to the most recent streak loss, preserved for Streak Repair.
  final int previousStreak;

  /// ISO date string (YYYY-MM-DD) of the most recent day a streak increment was awarded.
  final String? lastStreakDate;

  /// Timestamp of the user's most recent login.
  final DateTime? lastLoginDate;

  /// Raw underlying premium subscription flag.
  final bool _rawIsPremium;

  /// Whether the user's email address has been verified.
  final bool isEmailVerified;

  /// Timestamp when the premium subscription expires.
  final DateTime? premiumExpiryDate;

  /// Category mastery percentages keyed by category identifier.
  final Map<String, int> categoryStats;

  /// Highest unlocked level index keyed by game type.
  final Map<String, int> unlockedLevels;

  /// Completed level indices keyed by game type.
  final Map<String, List<int>> completedLevels;

  /// Star ratings earned keyed by game type and level string.
  final Map<String, Map<String, int>> starRatings;

  /// Phase completion status for Learn→Practice→Test per game per level.
  /// Keys: gameType name -> level string -> completed phase set.
  final Map<String, Map<String, Set<String>>> phaseProgress;

  /// Identifiers of all badges unlocked by the user.
  final List<String> badges;

  /// Count of available streak freeze tokens.
  final int streakFreezes;

  /// Count of individual hint tokens.
  final int hintCount;

  /// Count of bulk hint packs available.
  final int hintPacks;

  /// Count of available double XP tokens.
  final int doubleXP;

  /// Timestamp when active double XP multiplier expires.
  final DateTime? doubleXPExpiry;

  /// Daily XP earnings history keyed by date string.
  final Map<String, int> dailyXpHistory;

  /// Recent activity event logs.
  final List<Map<String, dynamic>> recentActivities;

  /// Timestamp of the last VIP gift redemption.
  final DateTime? lastVipGiftDate;

  /// Timestamp of the last daily reward claim.
  final DateTime? lastDailyRewardDate;

  /// Identifier of the primary Vowl mascot chosen by user.
  final String? vowlMascot;

  /// Identifier of the equipped Vowl mascot accessory (legacy single-slot).
  final String? vowlEquippedAccessory;

  /// Multi-slot equipped accessories (`AccessorySlot` -> accessory key).
  final Map<AccessorySlot, String> vowlEquippedAccessories;

  /// List of Vowl mascot accessories unlocked.
  final List<String> vowlOwnedAccessories;

  /// List of Vowl mascot characters unlocked.
  final List<String> vowlOwnedMascots;

  /// Streak milestone day counts already claimed.
  final List<int> claimedStreakMilestones;

  /// Level milestones already claimed.
  final List<int> claimedLevelMilestones;

  /// Trophy and badge bounty rewards already claimed.
  final List<String> claimedBadgeRewards;

  /// Audit history log of coin transactions.
  final List<Map<String, dynamic>> coinHistory;

  /// Whether the user owns a permanent XP boost.
  final bool hasPermanentXPBoost;

  /// Count of golden keys owned.
  final int keys;

  /// Previous leaderboard rank.
  final int? previousRank;

  /// ISO week key associated with previous leaderboard rank (e.g. '2026-W45').
  final String? previousRankWeekKey;

  // ---------------------------------------------------------------------------
  // Viral Social & Ambassador Engine (persisted)
  // ---------------------------------------------------------------------------
  /// Unique viral referral code assigned to user (e.g. 'VOWL-7K9A').
  final String? referralCode;

  /// Referral code or user id of the ambassador who invited this user.
  final String? referredBy;

  /// Referral code entered by user awaiting completion of Adventure Level 1 to activate bonus.
  final String? pendingReferralCode;

  /// Whether this user has already entered an invite code and claimed onboarding bonus.
  final bool hasClaimedReferral;

  /// Lifetime count of friends who joined via this user's code and completed Level 1.
  final int totalReferralsCount;

  /// Monthly count of completed referrals for the current Monthly Ambassador Cup.
  final int monthlyReferralsCount;

  /// Year-Month key (e.g. '2026-11') tracking the active Ambassador Cup cycle.
  final String? currentReferralMonthKey;

  /// Month keys (e.g. ['2026-10']) for which Ambassador Cup podium rewards have been claimed.
  final List<String> claimedAmbassadorRewardMonthKeys;

  /// Week keys (e.g. ['2026-W44']) for which Sunday Weekly Leaderboard rewards have been claimed.
  final List<String> claimedWeeklyRewardWeekKeys;

  // ---------------------------------------------------------------------------
  // 1v1 PvP Arena & Duels (persisted)
  // ---------------------------------------------------------------------------
  /// Number of 1v1 PvP staking duels played today.
  final int dailyDuelsPlayedToday;

  /// Timestamp of the last 1v1 PvP staking duel played.
  final DateTime? lastDuelDate;

  /// Total count of 1v1 PvP staking duel victories.
  final int duelWins;

  /// Total count of 1v1 PvP staking duel losses.
  final int duelLosses;

  // ---------------------------------------------------------------------------
  // Account-Synced Learning Preferences (reinstall & cross-device restore)
  // ---------------------------------------------------------------------------
  /// Selected UI interface language BCP-47 code (e.g. 'en', 'hi').
  final String? appLocale;

  /// Selected offline translation target language BCP-47 code (e.g. 'hi', 'es').
  final String? translationTargetLang;

  /// Selected English pronunciation voice preset ID (e.g. 'clear_guide', 'indian_english').
  final String? ttsVoicePreset;

  /// Whether this account has completed the one-time WelcomeSetupScreen.
  final bool hasCompletedWelcomeSetup;

  /// Discovered starting English tier (`'beginner'`, `'intermediate'`, `'advanced'`).
  final String? skillTier;

  /// Silent placement score (`0..100`) from the Egg-Crack prologue.
  final int? placementScore;

  /// Optional custom nickname given by the user to their hatched buddy
  /// (legacy single-string field retained for backward compatibility).
  final String? buddyNickname;

  /// Per-buddy custom nicknames keyed by mascot ID (e.g. `{'vowl_prime': 'Bro'}`).
  final Map<String, String> buddyNicknames;

  // ---------------------------------------------------------------------------
  // Slim Leaderboard Cache Summaries (used when dailyXpHistory / completedLevels
  // are omitted from metadata/leaderboard_cache to stay well under 1 MiB)
  // ---------------------------------------------------------------------------
  /// Precomputed weekly XP from `metadata/leaderboard_cache` (nullable on full docs).
  final int? cachedWeeklyExp;

  /// Precomputed previous-week XP from `metadata/leaderboard_cache`.
  final int? cachedPreviousWeeklyExp;

  /// ISO-8601 week key matching [cachedWeeklyExp] (e.g. '2026-W49').
  final String? cachedWeeklyExpWeekKey;

  /// Precomputed completed levels count from `metadata/leaderboard_cache`.
  final int? cachedCompletedLevelsCount;

  /// Creates a [UserEntity] instance.
  const UserEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.fcmToken,
    this.coins = 0,
    this.totalExp = 0,
    this.isAdmin = false,
    this.currentStreak = 0,
    this.previousStreak = 0,
    this.lastStreakDate,
    this.lastLoginDate,
    this.isEmailVerified = false,
    bool isPremium = false,
    this.premiumExpiryDate,
    this.categoryStats = const {},
    // Single source of truth via UserGameConstants — no more inline duplication.
    this.unlockedLevels = UserGameConstants.kDefaultUnlockedLevels,
    this.completedLevels = const {},
    this.starRatings = const {},
    this.phaseProgress = const {},
    this.badges = const [],
    this.streakFreezes = 0,
    this.hintCount = 0,
    this.hintPacks = 0,
    this.doubleXP = 0,
    this.doubleXPExpiry,
    this.dailyXpHistory = const {},
    this.recentActivities = const [],
    this.lastVipGiftDate,
    this.lastDailyRewardDate,
    this.vowlMascot,
    this.vowlEquippedAccessory,
    this.vowlEquippedAccessories = const {},
    this.vowlOwnedAccessories = const [],
    this.vowlOwnedMascots = UserGameConstants.kDefaultVowlOwnedMascots,
    this.claimedStreakMilestones = const [],
    this.claimedLevelMilestones = const [],
    this.claimedBadgeRewards = const [],
    this.coinHistory = const [],
    this.hasPermanentXPBoost = false,
    this.keys = 0,
    this.previousRank,
    this.previousRankWeekKey,
    this.referralCode,
    this.referredBy,
    this.pendingReferralCode,
    this.hasClaimedReferral = false,
    this.totalReferralsCount = 0,
    this.monthlyReferralsCount = 0,
    this.currentReferralMonthKey,
    this.claimedAmbassadorRewardMonthKeys = const [],
    this.claimedWeeklyRewardWeekKeys = const [],
    this.dailyDuelsPlayedToday = 0,
    this.lastDuelDate,
    this.duelWins = 0,
    this.duelLosses = 0,
    this.appLocale,
    this.translationTargetLang,
    this.ttsVoicePreset,
    this.hasCompletedWelcomeSetup = false,
    this.skillTier,
    this.placementScore,
    this.buddyNickname,
    this.buddyNicknames = const {},
    this.cachedWeeklyExp,
    this.cachedPreviousWeeklyExp,
    this.cachedWeeklyExpWeekKey,
    this.cachedCompletedLevelsCount,
  }) : _rawIsPremium = isPremium;

  // ---------------------------------------------------------------------------
  // Derived getters
  // ---------------------------------------------------------------------------

  /// Current user level derived from total XP.
  int get level => (totalExp / UserGameConstants.kXpPerLevel).floor() + 1;

  /// Effective multi-slot accessory map, falling back to legacy [vowlEquippedAccessory]
  /// when [vowlEquippedAccessories] has not yet been populated.
  Map<AccessorySlot, String> get effectiveEquippedAccessories {
    if (vowlEquippedAccessories.isNotEmpty) return vowlEquippedAccessories;
    if (VowlAssets.hasAccessory(vowlEquippedAccessory)) {
      return {
        VowlAssets.getAccessorySlot(vowlEquippedAccessory!):
            vowlEquippedAccessory!,
      };
    }
    return const {};
  }

  /// Returns the custom nickname saved for [mascotId] (or active [vowlMascot]
  /// when omitted), falling back to legacy [buddyNickname] only for the active
  /// mascot when per-buddy [buddyNicknames] has not yet been populated.
  String? getBuddyNickname([String? mascotId]) {
    final targetKey = VowlAssets.resolveMascotKey(mascotId ?? vowlMascot);
    final perBuddy = buddyNicknames[targetKey]?.trim();
    if (perBuddy != null && perBuddy.isNotEmpty) return perBuddy;
    final activeKey = VowlAssets.resolveMascotKey(vowlMascot);
    if (buddyNicknames.isEmpty && targetKey == activeKey) {
      final legacy = buddyNickname?.trim();
      if (legacy != null && legacy.isNotEmpty) return legacy;
    }
    return null;
  }

  /// Returns a new unmodifiable [buddyNicknames] map updated for [mascotId]
  /// (or active [vowlMascot]). Preserves legacy [buddyNickname] under the active
  /// buddy before modifying another buddy. When [nickname] is null/empty or
  /// equals the species default, removes that buddy's entry to restore default.
  Map<String, String> updatedBuddyNicknames({
    String? mascotId,
    required String? nickname,
  }) {
    final targetKey = VowlAssets.resolveMascotKey(mascotId ?? vowlMascot);
    final activeKey = VowlAssets.resolveMascotKey(vowlMascot);
    final next = Map<String, String>.from(buddyNicknames);
    if (next.isEmpty) {
      final legacy = buddyNickname?.trim();
      if (legacy != null && legacy.isNotEmpty && targetKey != activeKey) {
        next[activeKey] = legacy;
      }
    }
    final cleaned = nickname?.trim();
    final defaultName = VowlAssets.getMascotName(targetKey);
    if (cleaned == null || cleaned.isEmpty || cleaned == defaultName) {
      next.remove(targetKey);
    } else {
      next[targetKey] = cleaned;
    }
    return Map<String, String>.unmodifiable(next);
  }

  /// Total number of individual game levels completed.
  int get totalLevelsCompleted {
    if (completedLevels.isNotEmpty) {
      var count = 0;
      for (final levels in completedLevels.values) {
        count += levels.length;
      }
      return count;
    }
    return cachedCompletedLevelsCount ?? 0;
  }

  /// Whether the Double XP power-up is currently active.
  bool get isDoubleXPActive {
    if (doubleXPExpiry == null) return false;
    return doubleXPExpiry!.isAfter(DateTime.now());
  }

  /// Whether the user has an active premium subscription.
  /// Automatically checks if [premiumExpiryDate] has passed.
  bool get isPremium =>
      _rawIsPremium &&
      (premiumExpiryDate == null || premiumExpiryDate!.isAfter(DateTime.now()));

  /// Raw stored premium flag before date evaluation.
  bool get rawIsPremium => _rawIsPremium;

  /// Alias for [isPremium], ensuring active status.
  bool get hasActivePremium => isPremium;

  /// Whether the user is eligible to claim today's VIP gift.
  bool get isVipGiftAvailable {
    if (!hasActivePremium) return false;
    if (lastVipGiftDate == null) return true;
    final now = DateTime.now();
    final last = lastVipGiftDate!;
    return last.year != now.year ||
        last.month != now.month ||
        last.day != now.day;
  }

  /// Whether the user has logged learning activity or secured their daily streak today.
  bool get isTodayActive {
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if ((dailyXpHistory[todayKey] ?? 0) > 0) {
      return true;
    }
    if (lastLoginDate != null &&
        lastLoginDate!.year == now.year &&
        lastLoginDate!.month == now.month &&
        lastLoginDate!.day == now.day &&
        currentStreak > 0) {
      return true;
    }
    return false;
  }

  /// Total XP earned today based on [dailyXpHistory].
  int get todayExp {
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return dailyXpHistory[todayKey] ?? 0;
  }

  /// Whether the user has completed at least one learning lesson or earned XP today.
  bool get hasCompletedDailyGoal {
    final now = DateTime.now();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return todayExp > 0 ||
        (lastStreakDate != null && lastStreakDate == todayKey);
  }

  static String _isoWeekKeyUtc(DateTime utcDate) {
    final midnight = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
    final thursday = midnight.add(Duration(days: 4 - midnight.weekday));
    final firstDayOfYear = DateTime.utc(thursday.year, 1, 1);
    final dayOfYear = thursday.difference(firstDayOfYear).inDays;
    final weekNumber = (dayOfYear ~/ 7) + 1;
    return '${thursday.year}-W${weekNumber.toString().padLeft(2, '0')}';
  }

  /// Computes the total XP earned in the current ISO week (Monday through Sunday)
  /// by summing entries in [dailyXpHistory] matching the dates of this week,
  /// or falling back to slim `leaderboard_cache` summaries when omitted.
  /// Automatically rolls over to 0 on Monday 00:00 UTC without database wipes.
  int get currentWeeklyExp {
    final now = DateTime.now().toUtc();
    if (dailyXpHistory.isNotEmpty) {
      final daysSinceMonday = (now.weekday - 1) % 7;
      final monday = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: daysSinceMonday));
      var sum = 0;
      for (int i = 0; i < 7; i++) {
        final day = monday.add(Duration(days: i));
        final key =
            '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        sum += dailyXpHistory[key] ?? 0;
      }
      return sum;
    }
    if (cachedWeeklyExp != null) {
      final curKey = _isoWeekKeyUtc(now);
      if (cachedWeeklyExpWeekKey == null || cachedWeeklyExpWeekKey == curKey) {
        return cachedWeeklyExp!;
      }
    }
    return 0;
  }

  /// Computes the total XP earned in the previous ISO week (Monday through Sunday)
  /// by summing entries in [dailyXpHistory] matching the dates of that week,
  /// or falling back to slim `leaderboard_cache` summaries when omitted.
  int get previousWeeklyExp {
    final now = DateTime.now().toUtc();
    if (dailyXpHistory.isNotEmpty) {
      final daysSinceMonday = (now.weekday - 1) % 7;
      final prevMonday = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: daysSinceMonday + 7));
      var sum = 0;
      for (int i = 0; i < 7; i++) {
        final day = prevMonday.add(Duration(days: i));
        final key =
            '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        sum += dailyXpHistory[key] ?? 0;
      }
      return sum;
    }
    final curKey = _isoWeekKeyUtc(now);
    final prevKey = _isoWeekKeyUtc(now.subtract(const Duration(days: 7)));
    if (cachedWeeklyExpWeekKey == prevKey && cachedWeeklyExp != null) {
      return cachedWeeklyExp!;
    }
    if ((cachedWeeklyExpWeekKey == null || cachedWeeklyExpWeekKey == curKey) &&
        cachedPreviousWeeklyExp != null) {
      return cachedPreviousWeeklyExp!;
    }
    return 0;
  }

  // ---------------------------------------------------------------------------
  // Mastery getters (delegates to QuestType subtypes)
  // ---------------------------------------------------------------------------

  List<String> get earnedBadges => badges;

  int get speakingMastery => getCategoryProgress(QuestType.speaking);
  int get readingMastery => getCategoryProgress(QuestType.reading);
  int get writingMastery => getCategoryProgress(QuestType.writing);
  int get vocabularyMastery => getCategoryProgress(QuestType.vocabulary);
  int get grammarMastery => getCategoryProgress(QuestType.grammar);
  int get listeningMastery => getCategoryProgress(QuestType.listening);
  int get accentMastery => getCategoryProgress(QuestType.accent);
  int get roleplayMastery => getCategoryProgress(QuestType.roleplay);

  /// Returns the highest [categoryStats] score across all non-legacy subtypes
  /// of [type]. Returns 0 if the type has no tracked subtypes.
  int getCategoryProgress(QuestType type) {
    final subtypes = type.subtypes.where((s) => !s.isLegacy).toList();
    if (subtypes.isEmpty) return 0;
    var maxProgress = 0;
    for (final subtype in subtypes) {
      final progress = categoryStats[subtype.name] ?? 0;
      if (progress > maxProgress) maxProgress = progress;
    }
    return maxProgress;
  }

  /// Returns the total number of levels cleared across all non-legacy subtypes
  /// of [type] (i.e., sum of completed levels arrays for each subtype).
  int getTotalCategoryLevelsCleared(QuestType type) {
    final subtypes = type.subtypes.where((s) => !s.isLegacy).toList();
    var totalCleared = 0;
    for (final subtype in subtypes) {
      totalCleared += completedLevels[subtype.name]?.length ?? 0;
    }
    return totalCleared;
  }

  /// Returns the theoretical maximum levels available for [type]
  /// (200 levels × number of non-legacy subtypes).
  int getMaxCategoryLevels(QuestType type) {
    return type.subtypes.where((s) => !s.isLegacy).length * 200;
  }

  /// Maps a raw level index to its effective (display) level, wrapping levels
  /// above 200 into a 150–199 repeating range.
  ///
  /// NOTE: [categoryOrGame] is intentionally accepted but not currently used
  /// in the wrap calculation — every category wraps identically today. It is
  /// kept in the signature (rather than removed) because removing a public
  /// parameter would be a breaking change for every call site across the app,
  /// which is outside the visibility of this review. If a future requirement
  /// needs per-category wrap thresholds, this is where that branch belongs;
  /// if it's confirmed nothing will ever need that, this parameter is safe to
  /// delete in a dedicated follow-up that also updates all call sites.
  int getEffectiveLevel(String categoryOrGame, int level) {
    if (level <= 200) return level;
    return 150 + ((level - 201) % 50);
  }

  /// Returns the set of completed phase names (e.g. {'learn', 'practice', 'test'})
  /// for a specific game subtype and level.
  Set<String> getCompletedPhases(String gameType, int level) {
    return phaseProgress[gameType]?[level.toString()] ?? const {};
  }

  /// Whether a specific phase is completed for a game subtype and level.
  bool isPhaseCompleted(String gameType, int level, String phase) {
    return getCompletedPhases(gameType, level).contains(phase);
  }

  /// Returns a clean, production-grade display name.
  /// If [displayName] is null, empty, or a legacy sentinel like "Unknown User",
  /// it gracefully derives a formatted name from [email] (capitalized) or returns [fallback].
  String getSafeDisplayName({String fallback = 'Vowl Learner'}) {
    final name = displayName?.trim();
    if (name != null &&
        name.isNotEmpty &&
        name.toLowerCase() != 'unknown user' &&
        name.toLowerCase() != 'unknown' &&
        name.toLowerCase() != 'traveler' &&
        name.toLowerCase() != 'vowl learner') {
      return name;
    }
    if (email.isNotEmpty && email.contains('@')) {
      final prefix = email
          .split('@')
          .first
          .replaceAll(RegExp(r'[._\-+0-9]+'), ' ')
          .trim();
      if (prefix.isNotEmpty) {
        return prefix
            .split(' ')
            .where((s) => s.isNotEmpty)
            .map(
              (w) =>
                  w[0].toUpperCase() +
                  (w.length > 1 ? w.substring(1).toLowerCase() : ''),
            )
            .join(' ');
      }
      final rawPrefix = email.split('@').first.trim();
      if (rawPrefix.isNotEmpty) {
        return rawPrefix[0].toUpperCase() + rawPrefix.substring(1);
      }
    }
    return fallback;
  }

  /// Convenience getter returning [getSafeDisplayName] with the default fallback.
  String get safeDisplayName => getSafeDisplayName();

  /// Effective monthly referrals count, automatically zeroing if the month rolled over.
  int get activeMonthlyReferralsCount {
    final now = DateTime.now().toUtc();
    final thisMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    if (currentReferralMonthKey == thisMonthKey) {
      return monthlyReferralsCount;
    }
    return 0;
  }

  /// Total 1v1 PvP staking duels played.
  int get totalDuelsPlayed => duelWins + duelLosses;

  /// Win rate percentage in 1v1 PvP staking duels (0.0 to 100.0).
  double get duelWinRate {
    if (totalDuelsPlayed == 0) return 0.0;
    return (duelWins / totalDuelsPlayed) * 100.0;
  }

  // ---------------------------------------------------------------------------
  // copyWith — supports explicit null to clear optional fields
  // ---------------------------------------------------------------------------

  // ignore: long-parameter-list
  UserEntity copyWith({
    // Non-nullable fields use standard nullable param (null = keep existing).
    List<String>? badges,
    Map<String, int>? categoryStats,
    List<int>? claimedLevelMilestones,
    List<int>? claimedStreakMilestones,
    List<String>? claimedBadgeRewards,
    List<Map<String, dynamic>>? coinHistory,
    int? coins,
    Map<String, List<int>>? completedLevels,
    Map<String, Map<String, int>>? starRatings,
    Map<String, Map<String, Set<String>>>? phaseProgress,
    int? currentStreak,
    int? previousStreak,
    Map<String, int>? dailyXpHistory,
    int? doubleXP,
    int? hintCount,
    int? hintPacks,
    bool? isAdmin,
    bool? isEmailVerified,
    bool? isPremium,
    int? streakFreezes,
    int? totalExp,
    Map<String, int>? unlockedLevels,
    bool? hasPermanentXPBoost,
    List<String>? vowlOwnedAccessories,
    List<String>? vowlOwnedMascots,
    Map<AccessorySlot, String>? vowlEquippedAccessories,
    List<Map<String, dynamic>>? recentActivities,
    int? keys,
    int? previousRank,
    String? previousRankWeekKey,
    bool? hasClaimedReferral,
    int? totalReferralsCount,
    int? monthlyReferralsCount,
    List<String>? claimedAmbassadorRewardMonthKeys,
    List<String>? claimedWeeklyRewardWeekKeys,
    int? dailyDuelsPlayedToday,
    int? duelWins,
    int? duelLosses,
    bool? hasCompletedWelcomeSetup,
    Map<String, String>? buddyNicknames,

    // Nullable fields use Object? + _absent sentinel so callers can pass null
    // explicitly to clear the value, or omit entirely to preserve existing.
    Object? displayName = _absent,
    Object? photoUrl = _absent,
    Object? fcmToken = _absent,
    Object? lastLoginDate = _absent,
    Object? lastStreakDate = _absent,
    Object? premiumExpiryDate = _absent,
    Object? doubleXPExpiry = _absent,
    Object? lastVipGiftDate = _absent,
    Object? lastDailyRewardDate = _absent,
    Object? vowlMascot = _absent,
    Object? vowlEquippedAccessory = _absent,
    Object? referralCode = _absent,
    Object? referredBy = _absent,
    Object? pendingReferralCode = _absent,
    Object? currentReferralMonthKey = _absent,
    Object? lastDuelDate = _absent,
    Object? appLocale = _absent,
    Object? translationTargetLang = _absent,
    Object? ttsVoicePreset = _absent,
    Object? skillTier = _absent,
    Object? placementScore = _absent,
    Object? buddyNickname = _absent,
    Object? cachedWeeklyExp = _absent,
    Object? cachedPreviousWeeklyExp = _absent,
    Object? cachedWeeklyExpWeekKey = _absent,
    Object? cachedCompletedLevelsCount = _absent,
  }) {
    return UserEntity(
      id: id,
      email: email,
      // Non-nullable: standard ?? pattern.
      badges: badges ?? this.badges,
      categoryStats: categoryStats ?? this.categoryStats,
      claimedLevelMilestones:
          claimedLevelMilestones ?? this.claimedLevelMilestones,
      claimedStreakMilestones:
          claimedStreakMilestones ?? this.claimedStreakMilestones,
      claimedBadgeRewards: claimedBadgeRewards ?? this.claimedBadgeRewards,
      coinHistory: coinHistory ?? this.coinHistory,
      coins: coins ?? this.coins,
      completedLevels: completedLevels ?? this.completedLevels,
      starRatings: starRatings ?? this.starRatings,
      phaseProgress: phaseProgress ?? this.phaseProgress,
      currentStreak: currentStreak ?? this.currentStreak,
      previousStreak: previousStreak ?? this.previousStreak,
      dailyXpHistory: dailyXpHistory ?? this.dailyXpHistory,
      doubleXP: doubleXP ?? this.doubleXP,
      hintCount: hintCount ?? this.hintCount,
      hintPacks: hintPacks ?? this.hintPacks,
      isAdmin: isAdmin ?? this.isAdmin,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isPremium: isPremium ?? _rawIsPremium,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      totalExp: totalExp ?? this.totalExp,
      unlockedLevels: unlockedLevels ?? this.unlockedLevels,
      hasPermanentXPBoost: hasPermanentXPBoost ?? this.hasPermanentXPBoost,
      vowlOwnedAccessories: vowlOwnedAccessories ?? this.vowlOwnedAccessories,
      vowlOwnedMascots: vowlOwnedMascots ?? this.vowlOwnedMascots,
      vowlEquippedAccessories:
          vowlEquippedAccessories ?? this.vowlEquippedAccessories,
      recentActivities: recentActivities ?? this.recentActivities,
      keys: keys ?? this.keys,
      previousRank: previousRank ?? this.previousRank,
      previousRankWeekKey: previousRankWeekKey ?? this.previousRankWeekKey,
      hasClaimedReferral: hasClaimedReferral ?? this.hasClaimedReferral,
      totalReferralsCount: totalReferralsCount ?? this.totalReferralsCount,
      monthlyReferralsCount:
          monthlyReferralsCount ?? this.monthlyReferralsCount,
      claimedAmbassadorRewardMonthKeys:
          claimedAmbassadorRewardMonthKeys ??
          this.claimedAmbassadorRewardMonthKeys,
      claimedWeeklyRewardWeekKeys:
          claimedWeeklyRewardWeekKeys ?? this.claimedWeeklyRewardWeekKeys,
      dailyDuelsPlayedToday:
          dailyDuelsPlayedToday ?? this.dailyDuelsPlayedToday,
      duelWins: duelWins ?? this.duelWins,
      duelLosses: duelLosses ?? this.duelLosses,
      hasCompletedWelcomeSetup:
          hasCompletedWelcomeSetup ?? this.hasCompletedWelcomeSetup,
      buddyNicknames: buddyNicknames ?? this.buddyNicknames,
      // Nullable: sentinel pattern — explicit null clears; absent preserves.
      displayName: identical(displayName, _absent)
          ? this.displayName
          : displayName as String?,
      photoUrl: identical(photoUrl, _absent)
          ? this.photoUrl
          : photoUrl as String?,
      fcmToken: identical(fcmToken, _absent)
          ? this.fcmToken
          : fcmToken as String?,
      lastLoginDate: identical(lastLoginDate, _absent)
          ? this.lastLoginDate
          : lastLoginDate as DateTime?,
      lastStreakDate: identical(lastStreakDate, _absent)
          ? this.lastStreakDate
          : lastStreakDate as String?,
      premiumExpiryDate: identical(premiumExpiryDate, _absent)
          ? this.premiumExpiryDate
          : premiumExpiryDate as DateTime?,
      doubleXPExpiry: identical(doubleXPExpiry, _absent)
          ? this.doubleXPExpiry
          : doubleXPExpiry as DateTime?,
      lastVipGiftDate: identical(lastVipGiftDate, _absent)
          ? this.lastVipGiftDate
          : lastVipGiftDate as DateTime?,
      lastDailyRewardDate: identical(lastDailyRewardDate, _absent)
          ? this.lastDailyRewardDate
          : lastDailyRewardDate as DateTime?,
      vowlMascot: identical(vowlMascot, _absent)
          ? this.vowlMascot
          : vowlMascot as String?,
      vowlEquippedAccessory: identical(vowlEquippedAccessory, _absent)
          ? this.vowlEquippedAccessory
          : vowlEquippedAccessory as String?,
      referralCode: identical(referralCode, _absent)
          ? this.referralCode
          : referralCode as String?,
      referredBy: identical(referredBy, _absent)
          ? this.referredBy
          : referredBy as String?,
      pendingReferralCode: identical(pendingReferralCode, _absent)
          ? this.pendingReferralCode
          : pendingReferralCode as String?,
      currentReferralMonthKey: identical(currentReferralMonthKey, _absent)
          ? this.currentReferralMonthKey
          : currentReferralMonthKey as String?,
      lastDuelDate: identical(lastDuelDate, _absent)
          ? this.lastDuelDate
          : lastDuelDate as DateTime?,
      appLocale: identical(appLocale, _absent)
          ? this.appLocale
          : appLocale as String?,
      translationTargetLang: identical(translationTargetLang, _absent)
          ? this.translationTargetLang
          : translationTargetLang as String?,
      ttsVoicePreset: identical(ttsVoicePreset, _absent)
          ? this.ttsVoicePreset
          : ttsVoicePreset as String?,
      skillTier: identical(skillTier, _absent)
          ? this.skillTier
          : skillTier as String?,
      placementScore: identical(placementScore, _absent)
          ? this.placementScore
          : placementScore as int?,
      buddyNickname: identical(buddyNickname, _absent)
          ? this.buddyNickname
          : buddyNickname as String?,
      cachedWeeklyExp: identical(cachedWeeklyExp, _absent)
          ? this.cachedWeeklyExp
          : cachedWeeklyExp as int?,
      cachedPreviousWeeklyExp: identical(cachedPreviousWeeklyExp, _absent)
          ? this.cachedPreviousWeeklyExp
          : cachedPreviousWeeklyExp as int?,
      cachedWeeklyExpWeekKey: identical(cachedWeeklyExpWeekKey, _absent)
          ? this.cachedWeeklyExpWeekKey
          : cachedWeeklyExpWeekKey as String?,
      cachedCompletedLevelsCount: identical(cachedCompletedLevelsCount, _absent)
          ? this.cachedCompletedLevelsCount
          : cachedCompletedLevelsCount as int?,
    );
  }

  // ---------------------------------------------------------------------------
  // Equality & hashCode
  // ---------------------------------------------------------------------------

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! UserEntity) return false;

    return other.id == id &&
        other.email == email &&
        other.displayName == displayName &&
        other.photoUrl == photoUrl &&
        other.fcmToken == fcmToken &&
        other.coins == coins &&
        other.totalExp == totalExp &&
        other.isAdmin == isAdmin &&
        other.currentStreak == currentStreak &&
        other.previousStreak == previousStreak &&
        other.lastStreakDate == lastStreakDate &&
        other.lastLoginDate == lastLoginDate &&
        other.isPremium == isPremium &&
        other.isEmailVerified == isEmailVerified &&
        other.premiumExpiryDate == premiumExpiryDate &&
        _mapEq.equals(other.categoryStats, categoryStats) &&
        _mapEq.equals(other.unlockedLevels, unlockedLevels) &&
        _deepEq.equals(other.completedLevels, completedLevels) &&
        _deepEq.equals(other.starRatings, starRatings) &&
        _deepEq.equals(other.phaseProgress, phaseProgress) &&
        _listEq.equals(other.badges, badges) &&
        other.streakFreezes == streakFreezes &&
        other.hintCount == hintCount &&
        other.hintPacks == hintPacks &&
        other.doubleXP == doubleXP &&
        other.doubleXPExpiry == doubleXPExpiry &&
        _mapEq.equals(other.dailyXpHistory, dailyXpHistory) &&
        _deepEq.equals(other.recentActivities, recentActivities) &&
        other.lastVipGiftDate == lastVipGiftDate &&
        other.lastDailyRewardDate == lastDailyRewardDate &&
        other.vowlMascot == vowlMascot &&
        other.vowlEquippedAccessory == vowlEquippedAccessory &&
        _mapEq.equals(other.vowlEquippedAccessories, vowlEquippedAccessories) &&
        _listEq.equals(other.vowlOwnedAccessories, vowlOwnedAccessories) &&
        _listEq.equals(other.vowlOwnedMascots, vowlOwnedMascots) &&
        _listEq.equals(
          other.claimedStreakMilestones,
          claimedStreakMilestones,
        ) &&
        _listEq.equals(other.claimedLevelMilestones, claimedLevelMilestones) &&
        _listEq.equals(other.claimedBadgeRewards, claimedBadgeRewards) &&
        _deepEq.equals(other.coinHistory, coinHistory) &&
        other.hasPermanentXPBoost == hasPermanentXPBoost &&
        other.keys == keys &&
        other.previousRank == previousRank &&
        other.previousRankWeekKey == previousRankWeekKey &&
        other.referralCode == referralCode &&
        other.referredBy == referredBy &&
        other.pendingReferralCode == pendingReferralCode &&
        other.hasClaimedReferral == hasClaimedReferral &&
        other.totalReferralsCount == totalReferralsCount &&
        other.monthlyReferralsCount == monthlyReferralsCount &&
        other.currentReferralMonthKey == currentReferralMonthKey &&
        _listEq.equals(
          other.claimedAmbassadorRewardMonthKeys,
          claimedAmbassadorRewardMonthKeys,
        ) &&
        _listEq.equals(
          other.claimedWeeklyRewardWeekKeys,
          claimedWeeklyRewardWeekKeys,
        ) &&
        other.dailyDuelsPlayedToday == dailyDuelsPlayedToday &&
        other.lastDuelDate == lastDuelDate &&
        other.duelWins == duelWins &&
        other.duelLosses == duelLosses &&
        other.appLocale == appLocale &&
        other.translationTargetLang == translationTargetLang &&
        other.ttsVoicePreset == ttsVoicePreset &&
        other.hasCompletedWelcomeSetup == hasCompletedWelcomeSetup &&
        other.skillTier == skillTier &&
        other.placementScore == placementScore &&
        other.buddyNickname == buddyNickname &&
        _mapEq.equals(other.buddyNicknames, buddyNicknames) &&
        other.cachedWeeklyExp == cachedWeeklyExp &&
        other.cachedPreviousWeeklyExp == cachedPreviousWeeklyExp &&
        other.cachedWeeklyExpWeekKey == cachedWeeklyExpWeekKey &&
        other.cachedCompletedLevelsCount == cachedCompletedLevelsCount;
  }

  @override
  int get hashCode {
    // Split into groups for readability — Object.hashAll(Iterable) has no
    // argument-count ceiling (unlike the variadic Object.hash(a, b, ...),
    // which is capped at 20), so this chunking is a style choice, not a
    // technical requirement.
    final h1 = Object.hashAll([
      id,
      email,
      displayName,
      photoUrl,
      fcmToken,
      coins,
      totalExp,
      isAdmin,
      currentStreak,
      previousStreak,
      lastStreakDate,
      lastLoginDate,
      isPremium,
      isEmailVerified,
      premiumExpiryDate,
      _mapEq.hash(categoryStats),
      _mapEq.hash(unlockedLevels),
      _deepEq.hash(completedLevels),
      _deepEq.hash(starRatings),
      _deepEq.hash(phaseProgress),
      _listEq.hash(badges),
      streakFreezes,
      hintCount,
      hintPacks,
    ]);
    final h2 = Object.hashAll([
      doubleXP,
      doubleXPExpiry,
      _mapEq.hash(dailyXpHistory),
      _deepEq.hash(recentActivities),
      lastVipGiftDate,
      lastDailyRewardDate,
      vowlMascot,
      vowlEquippedAccessory,
      _mapEq.hash(vowlEquippedAccessories),
      _listEq.hash(vowlOwnedAccessories),
      _listEq.hash(vowlOwnedMascots),
      _listEq.hash(claimedStreakMilestones),
      _listEq.hash(claimedLevelMilestones),
      _listEq.hash(claimedBadgeRewards),
      _deepEq.hash(coinHistory),
      hasPermanentXPBoost,
      keys,
      previousRank,
      previousRankWeekKey,
    ]);
    final h3 = Object.hashAll([
      referralCode,
      referredBy,
      pendingReferralCode,
      hasClaimedReferral,
      totalReferralsCount,
      monthlyReferralsCount,
      currentReferralMonthKey,
      _listEq.hash(claimedAmbassadorRewardMonthKeys),
      _listEq.hash(claimedWeeklyRewardWeekKeys),
      dailyDuelsPlayedToday,
      lastDuelDate,
      duelWins,
      duelLosses,
      appLocale,
      translationTargetLang,
      ttsVoicePreset,
      hasCompletedWelcomeSetup,
      skillTier,
      placementScore,
      buddyNickname,
      _mapEq.hash(buddyNicknames),
      cachedWeeklyExp,
      cachedPreviousWeeklyExp,
      cachedWeeklyExpWeekKey,
      cachedCompletedLevelsCount,
    ]);
    return Object.hash(h1, h2, h3);
  }
}

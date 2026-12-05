import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/injection_container.dart';

/// Abstract contract defining the Remote Configuration service interface.
///
/// Decouples remote config parameters from Firebase SDK concrete dependencies,
/// satisfying the SOLID Dependency Inversion Principle (DIP).
abstract class RemoteConfigService {
  /// Factory mapping constructor supporting seamless backwards compatibility for callers.
  factory RemoteConfigService(FirebaseRemoteConfig remoteConfig) =
      FirebaseRemoteConfigService;

  /// Initializes default values and triggers remote fetch/activation sequences.
  Future<void> init();

  /// Ensures initialization (defaults + first fetch attempt) has completed.
  /// Safe to call concurrently; deduplicates in-flight fetches.
  Future<void> ensureInitialized();

  /// Attempts a fresh fetch and activation from Firebase Remote Config.
  /// Returns `true` if remote values are fresh after the call.
  Future<bool> refresh();

  /// True once `init()` has successfully fetched and activated values from
  /// the server at least once in this app session. False means every
  /// getter below is currently serving local fallback defaults or cached
  /// disk values only (e.g. because the device was offline during `init()`).
  bool get isRemoteDataFresh;

  /// Gets the ad presentation frequency multiplier.
  double get adFrequencyMultiplier;

  /// Determines if three-fold coin/experience multipliers are activated.
  bool get tripleRewardsEnabled;

  /// Gets the minimum client application version required to run.
  String get minAppVersion;

  /// Gets the latest released application version available on stores.
  String get latestAppVersion;

  /// Gets release notes for the current update (optional custom bullet points).
  String get updateReleaseNotes;

  /// Gets an optional custom store URL or override for the app update.
  String get updateStoreUrl;

  /// Gets the standard coins rewarded per quest victory.
  int get coinsPerVictory;

  /// Gets the difficulty modifier applied to level quest engines.
  double get levelDifficultyModifier;

  /// Gets the dynamic maximum daily limit for rewarded ad claims.
  int get dailyRewardLimit;

  /// Cooldown between interstitial ads in minutes
  int get interstitialCooldownMinutes;

  /// Coin cost to purchase a hint
  int get hintCoinCost;
}

/// Concrete implementation of [RemoteConfigService] integrated with Firebase Remote Config.
class FirebaseRemoteConfigService implements RemoteConfigService {
  final FirebaseRemoteConfig _remoteConfig;

  // Configuration key constants to prevent typos and ensure maintainability
  static const String keyAdFrequencyMultiplier = 'ad_frequency_multiplier';
  static const String keyTripleRewardsEnabled = 'triple_rewards_enabled';
  static const String keyMinAppVersion = 'min_app_version';
  static const String keyLatestAppVersion = 'latest_app_version';
  static const String keyUpdateReleaseNotes = 'update_release_notes';
  static const String keyUpdateStoreUrl = 'update_store_url';
  static const String keyLevelDifficultyModifier = 'level_difficulty_modifier';
  static const String keyCoinsPerVictory = 'coins_per_victory';
  static const String keyDailyRewardLimit = 'daily_reward_limit';
  static const String keyInterstitialCooldownMinutes =
      'interstitial_cooldown_minutes';
  static const String keyHintCoinCost = 'hint_coin_cost';

  FirebaseRemoteConfigService(this._remoteConfig);

  bool _isRemoteDataFresh = false;
  bool _defaultsConfigured = false;
  Future<void>? _initFuture;
  DateTime? _lastManualRefreshAt;

  @override
  bool get isRemoteDataFresh => _isRemoteDataFresh;

  @override
  Future<void> init() {
    if (_isRemoteDataFresh) return Future.value();
    _initFuture ??= _performInit().whenComplete(() => _initFuture = null);
    return _initFuture!;
  }

  @override
  Future<void> ensureInitialized() {
    if (_isRemoteDataFresh) return Future.value();
    if (_initFuture != null) return _initFuture!;
    return init();
  }

  @override
  Future<bool> refresh() async {
    await ensureInitialized();
    final now = DateTime.now();
    final lastManual = _lastManualRefreshAt;
    if (lastManual != null &&
        now.difference(lastManual) < const Duration(seconds: 60)) {
      return _isRemoteDataFresh;
    }

    try {
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 15),
          minimumFetchInterval: Duration.zero,
        ),
      );
      await _remoteConfig.fetchAndActivate();
      _lastManualRefreshAt = DateTime.now();
      _isRemoteDataFresh = true;
      return true;
    } catch (e) {
      if (sl.isRegistered<AppLogger>()) {
        sl<AppLogger>().warning(
          'RemoteConfigService: Manual refresh failed ($e)',
        );
      }
      return false;
    } finally {
      try {
        await _remoteConfig.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 15),
            minimumFetchInterval: kDebugMode
                ? Duration.zero
                : const Duration(hours: 1),
          ),
        );
      } catch (_) {}
    }
  }

  Future<void> _performInit() async {
    try {
      if (!_defaultsConfigured) {
        // 1. Establish offline local fallback defaults
        await _remoteConfig.setDefaults(const {
          keyAdFrequencyMultiplier: 1.0,
          keyTripleRewardsEnabled: true,
          keyMinAppVersion: '1.0.0',
          keyLatestAppVersion: '1.0.0',
          keyUpdateReleaseNotes: '',
          keyUpdateStoreUrl: '',
          keyLevelDifficultyModifier: 1.0,
          keyCoinsPerVictory: 10,
          keyDailyRewardLimit: 5,
          keyInterstitialCooldownMinutes: 3,
          keyHintCoinCost: 15,
        });

        // 2. Configure fetch settings (instantly flush caches in local dev mode)
        await _remoteConfig.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 15),
            minimumFetchInterval: kDebugMode
                ? Duration.zero
                : const Duration(hours: 1),
          ),
        );
        _defaultsConfigured = true;
      }

      // 3. Fetch and activate values from Google Remote servers
      await _remoteConfig.fetchAndActivate();
      _isRemoteDataFresh = true;
    } catch (e) {
      if (sl.isRegistered<AppLogger>()) {
        sl<AppLogger>().error(
          'RemoteConfigService: Local config initialization completed; remote fetch bypassed',
          error: e,
        );
      }
    }
  }

  @override
  double get adFrequencyMultiplier =>
      _remoteConfig.getDouble(keyAdFrequencyMultiplier);

  @override
  bool get tripleRewardsEnabled =>
      _remoteConfig.getBool(keyTripleRewardsEnabled);

  @override
  String get minAppVersion => _remoteConfig.getString(keyMinAppVersion);

  @override
  String get latestAppVersion => _remoteConfig.getString(keyLatestAppVersion);

  @override
  String get updateReleaseNotes =>
      _remoteConfig.getString(keyUpdateReleaseNotes);

  @override
  String get updateStoreUrl => _remoteConfig.getString(keyUpdateStoreUrl);

  @override
  int get coinsPerVictory => _remoteConfig.getInt(keyCoinsPerVictory);

  @override
  double get levelDifficultyModifier =>
      _remoteConfig.getDouble(keyLevelDifficultyModifier);

  @override
  int get dailyRewardLimit => _remoteConfig.getInt(keyDailyRewardLimit);

  @override
  int get interstitialCooldownMinutes =>
      _remoteConfig.getInt(keyInterstitialCooldownMinutes);

  @override
  int get hintCoinCost => _remoteConfig.getInt(keyHintCoinCost);
}

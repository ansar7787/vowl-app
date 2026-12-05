import 'dart:async';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_version_helper.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/remote_config_service.dart';

/// Specifies the nature of an application update requirement.
enum AppUpdateType {
  /// The app is up to date or update prompt is silenced.
  none,

  /// An update is available, but the user may dismiss and continue playing.
  flexible,

  /// A critical breaking update is required before the app can be used.
  force,
}

/// Metadata describing available update state.
class AppUpdateInfo {
  final AppUpdateType type;
  final String currentVersion;
  final String latestVersion;
  final String minVersion;
  final String releaseNotes;
  final String storeUrl;
  final bool isRemoteDataFresh;

  const AppUpdateInfo({
    required this.type,
    required this.currentVersion,
    required this.latestVersion,
    required this.minVersion,
    required this.releaseNotes,
    required this.storeUrl,
    this.isRemoteDataFresh = true,
  });

  bool get hasUpdate => type != AppUpdateType.none;
  bool get isForced => type == AppUpdateType.force;
  bool get isFlexible => type == AppUpdateType.flexible;
}

/// Service interface responsible for app version tracking, update gates, and store launching.
abstract class AppUpdateService {
  /// Evaluates remote configuration against the currently installed build.
  /// If [ignoreFrequencyCap] is true, checks update status even if previously dismissed today.
  /// If [forceRemoteRefresh] is true, attempts a fresh fetch from Remote Config first.
  Future<AppUpdateInfo> checkForUpdate({
    bool ignoreFrequencyCap = false,
    bool forceRemoteRefresh = false,
  });

  /// Records that the user dismissed an optional update prompt for [version].
  Future<void> recordDismissal(String version);

  /// Launches the Google Play Store (or custom store URL) for Vowl.
  Future<bool> launchStore({String? customUrl});
}

/// Concrete production implementation of [AppUpdateService].
class AppUpdateServiceImpl implements AppUpdateService {
  static const String _prefKeyDismissedVersion =
      'vowl_last_dismissed_update_version';
  static const String _prefKeyDismissedTimestamp =
      'vowl_last_dismissed_update_timestamp';

  static const int flexibleDismissCooldownHours = 24;

  final RemoteConfigService _remoteConfig;
  final SharedPreferences? _preferences;
  final Future<PackageInfo> Function() _packageInfoProvider;
  final DateTime Function() _nowProvider;
  final Future<bool> Function(Uri uri)? _urlLauncher;
  final AnalyticsService? _analytics;

  AppUpdateServiceImpl({
    required RemoteConfigService remoteConfig,
    SharedPreferences? preferences,
    Future<PackageInfo> Function()? packageInfoProvider,
    DateTime Function()? nowProvider,
    Future<bool> Function(Uri uri)? urlLauncher,
    AnalyticsService? analytics,
  }) : _remoteConfig = remoteConfig,
       _preferences = preferences,
       _packageInfoProvider = packageInfoProvider ?? PackageInfo.fromPlatform,
       _nowProvider = nowProvider ?? DateTime.now,
       _urlLauncher = urlLauncher,
       _analytics = analytics;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ?? await SharedPreferences.getInstance();
  }

  AnalyticsService? get _effectiveAnalytics =>
      _analytics ??
      (sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null);

  @override
  Future<AppUpdateInfo> checkForUpdate({
    bool ignoreFrequencyCap = false,
    bool forceRemoteRefresh = false,
  }) async {
    try {
      // CRITICAL: Prevent startup race condition where MainWrapper checks for
      // updates before _initDeferredServices has fetched Firebase Remote Config.
      final bool isFresh;
      if (forceRemoteRefresh) {
        isFresh = await _remoteConfig.refresh();
      } else {
        if (!_remoteConfig.isRemoteDataFresh) {
          await _remoteConfig.ensureInitialized();
        }
        isFresh = _remoteConfig.isRemoteDataFresh;
      }

      final packageInfo = await _packageInfoProvider();
      final currentVersion = packageInfo.version;
      final minVersion = _remoteConfig.minAppVersion.trim();
      final rawLatest = _remoteConfig.latestAppVersion.trim();
      // Ensure displayed target version is never older than minVersion if only
      // min_app_version was bumped in Remote Config.
      final latestVersion =
          AppVersionHelper.compare(minVersion, rawLatest) > 0
              ? minVersion
              : rawLatest;
      final releaseNotes = _remoteConfig.updateReleaseNotes;
      final storeUrl = _remoteConfig.updateStoreUrl;

      // 1. Force update takes absolute precedence
      if (AppVersionHelper.isBelowMinVersion(currentVersion, minVersion)) {
        return AppUpdateInfo(
          type: AppUpdateType.force,
          currentVersion: currentVersion,
          latestVersion: latestVersion,
          minVersion: minVersion,
          releaseNotes: releaseNotes,
          storeUrl: storeUrl,
          isRemoteDataFresh: isFresh,
        );
      }

      // 2. Check for optional flexible update
      if (AppVersionHelper.isUpdateAvailable(currentVersion, latestVersion)) {
        if (!ignoreFrequencyCap) {
          final prefs = await _getPrefs();
          final dismissedVersion = AppVersionHelper.cleanDisplayVersion(
            prefs.getString(_prefKeyDismissedVersion) ?? '',
          );
          final cleanTarget = AppVersionHelper.cleanDisplayVersion(
            latestVersion,
          );
          final dismissedTimestamp =
              prefs.getInt(_prefKeyDismissedTimestamp) ?? 0;

          // If dismissed for the exact same target version in the last 24 hours, suppress
          if (dismissedVersion == cleanTarget && dismissedTimestamp > 0) {
            final lastDismissed = DateTime.fromMillisecondsSinceEpoch(
              dismissedTimestamp,
            );
            final hoursSince =
                _nowProvider().difference(lastDismissed).inHours;
            if (hoursSince >= 0 && hoursSince < flexibleDismissCooldownHours) {
              return AppUpdateInfo(
                type: AppUpdateType.none,
                currentVersion: currentVersion,
                latestVersion: latestVersion,
                minVersion: minVersion,
                releaseNotes: releaseNotes,
                storeUrl: storeUrl,
                isRemoteDataFresh: isFresh,
              );
            }
          }
        }

        return AppUpdateInfo(
          type: AppUpdateType.flexible,
          currentVersion: currentVersion,
          latestVersion: latestVersion,
          minVersion: minVersion,
          releaseNotes: releaseNotes,
          storeUrl: storeUrl,
          isRemoteDataFresh: isFresh,
        );
      }

      return AppUpdateInfo(
        type: AppUpdateType.none,
        currentVersion: currentVersion,
        latestVersion: latestVersion,
        minVersion: minVersion,
        releaseNotes: releaseNotes,
        storeUrl: storeUrl,
        isRemoteDataFresh: isFresh,
      );
    } catch (e, stack) {
      if (sl.isRegistered<AppLogger>()) {
        sl<AppLogger>().error(
          'AppUpdateService: Error evaluating update availability',
          error: e,
          stackTrace: stack,
        );
      }
      return const AppUpdateInfo(
        type: AppUpdateType.none,
        currentVersion: '1.0.0',
        latestVersion: '1.0.0',
        minVersion: '1.0.0',
        releaseNotes: '',
        storeUrl: '',
        isRemoteDataFresh: false,
      );
    }
  }

  @override
  Future<void> recordDismissal(String version) async {
    try {
      final prefs = await _getPrefs();
      final cleanVersion = AppVersionHelper.cleanDisplayVersion(version);
      await prefs.setString(_prefKeyDismissedVersion, cleanVersion);
      await prefs.setInt(
        _prefKeyDismissedTimestamp,
        _nowProvider().millisecondsSinceEpoch,
      );
      unawaited(
        _effectiveAnalytics?.logAppUpdateDismissed(
              targetVersion: cleanVersion,
            ) ??
            Future.value(),
      );
    } catch (e) {
      if (sl.isRegistered<AppLogger>()) {
        sl<AppLogger>().warning(
          'AppUpdateService: Failed to record update prompt dismissal: $e',
        );
      }
    }
  }

  Future<bool> _tryLaunchUri(Uri uri) async {
    if (_urlLauncher != null) {
      return await _urlLauncher(uri);
    }
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
    // Even if canLaunchUrl returns false on some Android 11+ OEMs,
    // attempt direct externalApplication launch for https links.
    if (uri.scheme == 'https' || uri.scheme == 'http') {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    return false;
  }

  @override
  Future<bool> launchStore({String? customUrl}) async {
    final target = (customUrl != null && customUrl.trim().isNotEmpty)
        ? customUrl.trim()
        : null;

    if (target != null) {
      final uri = Uri.tryParse(target);
      const allowedSchemes = {'https', 'http', 'market', 'itms-apps'};
      if (uri != null && allowedSchemes.contains(uri.scheme.toLowerCase())) {
        if (await _tryLaunchUri(uri)) {
          unawaited(
            _effectiveAnalytics?.logStoreListingOpened(source: 'update_custom') ??
                Future.value(),
          );
          return true;
        }
      }
    }

    // Try native Android market scheme first
    final marketUri = Uri.parse(AppUrls.playStoreMarketUrl);
    if (await _tryLaunchUri(marketUri)) {
      unawaited(
        _effectiveAnalytics?.logStoreListingOpened(source: 'update_market') ??
            Future.value(),
      );
      return true;
    }

    // Fall back to web Play Store link
    final webUri = Uri.parse(AppUrls.playStoreWebUrl);
    if (await _tryLaunchUri(webUri)) {
      unawaited(
        _effectiveAnalytics?.logStoreListingOpened(source: 'update_web') ??
            Future.value(),
      );
      return true;
    }

    if (sl.isRegistered<AppLogger>()) {
      sl<AppLogger>().warning(
        'AppUpdateService: Failed to launch Play Store listing',
      );
    }
    return false;
  }
}

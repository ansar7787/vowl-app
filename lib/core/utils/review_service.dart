import 'dart:async';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/injection_container.dart';

/// Abstract contract defining the In-App review rating system.
///
/// Decouples UI components from store rating native integrations,
/// in accordance with clean SOLID design rules.
abstract class ReviewService {
  /// Factory mapping constructor supporting seamless backwards compatibility for callers.
  factory ReviewService({
    InAppReview? inAppReview,
    SharedPreferences? preferences,
    NetworkInfo? networkInfo,
    AnalyticsService? analytics,
    DateTime Function()? nowProvider,
    Future<bool> Function(Uri uri)? storeUrlLauncher,
  }) = InAppReviewService;

  /// Records a completed quest/level with optional [stars] earned (0..3).
  ///
  /// Evaluates and triggers the system-native Play Store / App Store review
  /// prompt organically when engagement thresholds, performance quality,
  /// network readiness, and cooldown constraints are all satisfied.
  Future<void> notifyQuestCompleted({int stars = 3});

  /// Triggers the system-native rating prompt.
  ///
  /// When [force] is `false` (default), enforces the minimum cooldown window
  /// ([InAppReviewService.promptCooldownDaysLimit]) so Google Play's in-app
  /// review quota is never exhausted. When [force] is `true`, bypasses the
  /// local cooldown and quest count gates and requests the native dialog
  /// directly if supported by the device store.
  Future<void> triggerReviewPrompt({bool force = false});

  /// Opens the app's Play Store / App Store listing directly for manual
  /// user-initiated "Rate Vowl" actions (e.g. from Settings or About).
  ///
  /// Unlike [triggerReviewPrompt], this always navigates to the store page even
  /// if Google Play's in-app review quota has already been consumed.
  Future<bool> openStoreListing();
}

/// Concrete production implementation of [ReviewService] integrating with `in_app_review`.
class InAppReviewService implements ReviewService {
  final InAppReview _inAppReview;
  final SharedPreferences? _preferences;
  final NetworkInfo? _networkInfo;
  final AnalyticsService? _analytics;
  final DateTime Function() _nowProvider;
  final Future<bool> Function(Uri uri)? _storeUrlLauncher;

  // Configuration key constants
  static const String keyQuestsCompleted = 'review_quests_completed_count';
  static const String keyLastPromptTime = 'review_last_prompt_timestamp';
  static const String keyPromptCount = 'review_prompt_total_count';

  // Production tuning thresholds (Google Play In-App Review best practices)
  static const int minQuestsRequiredThreshold = 3;
  static const int promptCooldownDaysLimit = 30;
  static const int minStarsForOrganicPrompt = 2;

  // Serialization future chain to prevent concurrent SharedPreferences race conditions
  Future<void>? _activeChain;

  InAppReviewService({
    InAppReview? inAppReview,
    SharedPreferences? preferences,
    NetworkInfo? networkInfo,
    AnalyticsService? analytics,
    DateTime Function()? nowProvider,
    Future<bool> Function(Uri uri)? storeUrlLauncher,
  }) : _inAppReview = inAppReview ?? InAppReview.instance,
       _preferences = preferences,
       _networkInfo = networkInfo,
       _analytics = analytics,
       _nowProvider = nowProvider ?? DateTime.now,
       _storeUrlLauncher = storeUrlLauncher;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ?? await SharedPreferences.getInstance();
  }

  AppLogger? get _logger => sl.isRegistered<AppLogger>() ? sl<AppLogger>() : null;

  NetworkInfo? get _effectiveNetworkInfo =>
      _networkInfo ?? (sl.isRegistered<NetworkInfo>() ? sl<NetworkInfo>() : null);

  AnalyticsService? get _effectiveAnalytics =>
      _analytics ??
      (sl.isRegistered<AnalyticsService>() ? sl<AnalyticsService>() : null);

  @override
  Future<void> notifyQuestCompleted({int stars = 3}) async {
    final completer = Completer<void>();
    final previousChain = _activeChain;
    _activeChain = completer.future;

    try {
      if (previousChain != null) {
        await previousChain;
      }
      await _executeNotifyQuestCompleted(stars: stars);
    } finally {
      completer.complete();
    }
  }

  Future<void> _executeNotifyQuestCompleted({required int stars}) async {
    try {
      final prefs = await _getPrefs();
      int currentCount = prefs.getInt(keyQuestsCompleted) ?? 0;
      currentCount++;
      await prefs.setInt(keyQuestsCompleted, currentCount);

      _logger?.debug(
        'ReviewService: Quest completed count incremented to $currentCount (stars=$stars)',
      );

      // Only trigger organically on a positive "moment of delight" (>= 2 stars)
      // and when at least [minQuestsRequiredThreshold] quests have completed.
      if (stars < minStarsForOrganicPrompt ||
          currentCount < minQuestsRequiredThreshold) {
        return;
      }

      if (_isWithinCooldown(prefs)) {
        return;
      }

      // Skip automatic prompt when offline so we don't burn cooldown/quota
      // while Play Store cannot fetch review info.
      final net = _effectiveNetworkInfo;
      if (net != null) {
        final online = await net.hasRealConnection;
        if (!online) {
          _logger?.debug(
            'ReviewService: Device offline; deferring organic review prompt.',
          );
          return;
        }
      }

      await triggerReviewPrompt();
    } catch (e) {
      _logger?.error(
        'ReviewService: Error tracking completed quest',
        error: e,
      );
    }
  }

  bool _isWithinCooldown(SharedPreferences prefs) {
    final lastPrompt = prefs.getInt(keyLastPromptTime) ?? 0;
    if (lastPrompt <= 0) return false;
    final now = _nowProvider().millisecondsSinceEpoch;
    const cooldownInMillis = promptCooldownDaysLimit * 24 * 60 * 60 * 1000;
    return (now - lastPrompt) < cooldownInMillis;
  }

  @override
  Future<void> triggerReviewPrompt({bool force = false}) async {
    try {
      final prefs = await _getPrefs();

      if (!force && _isWithinCooldown(prefs)) {
        _logger?.debug(
          'ReviewService: Skipping review prompt (within $promptCooldownDaysLimit-day cooldown).',
        );
        return;
      }

      final isAvailable = await _inAppReview.isAvailable();
      if (!isAvailable) {
        _logger?.debug(
          'ReviewService: In-app review is not available on this device.',
        );
        return;
      }

      _logger?.debug(
        'ReviewService: Requesting native in-app review popup (force=$force).',
      );

      await _inAppReview.requestReview();

      // Persist cooldown & reset quest counter only after requestReview succeeds
      await prefs.setInt(keyQuestsCompleted, 0);
      await prefs.setInt(
        keyLastPromptTime,
        _nowProvider().millisecondsSinceEpoch,
      );
      final totalPrompts = (prefs.getInt(keyPromptCount) ?? 0) + 1;
      await prefs.setInt(keyPromptCount, totalPrompts);

      unawaited(
        _effectiveAnalytics?.logInAppReviewRequested(forced: force) ??
            Future.value(),
      );
    } catch (e) {
      _logger?.error(
        'ReviewService: Error displaying native review prompt',
        error: e,
      );
    }
  }

  @override
  Future<bool> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing();
      unawaited(
        _effectiveAnalytics?.logStoreListingOpened(source: 'in_app_review_sdk') ??
            Future.value(),
      );
      return true;
    } catch (e) {
      _logger?.warning(
        'ReviewService: openStoreListing SDK call failed, falling back to URL: $e',
      );
    }

    // Fallback to market:// then https:// Play Store listing
    for (final rawUrl in const [
      AppUrls.playStoreMarketUrl,
      AppUrls.playStoreWebUrl,
    ]) {
      final uri = Uri.parse(rawUrl);
      try {
        final launched = _storeUrlLauncher != null
            ? await _storeUrlLauncher(uri)
            : await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (launched) {
          unawaited(
            _effectiveAnalytics?.logStoreListingOpened(source: 'url_fallback') ??
                Future.value(),
          );
          return true;
        }
      } catch (_) {}
    }

    return false;
  }
}

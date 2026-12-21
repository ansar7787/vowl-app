import 'dart:async';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Represents standard application-level network connection statuses.
///
/// Decouples the presentation and domain logic from third-party library classes,
/// ensuring high compliance with the Dependency Inversion Principle.
enum AppNetworkStatus { online, offline }

/// Abstract contract for verifying internet connectivity status.
abstract class NetworkInfo {
  /// Resolves the current network connectivity status in a future.
  Future<bool> get isConnected;

  /// Resolves true if the device has an actual physical internet connection,
  /// bypassing any gameplay/tier overrides (like [setPremiumOverride]).
  ///
  /// Strictly used for mission-critical network flows:
  /// Sign out, Delete account, Password reset, and In-App purchases.
  Future<bool> get hasRealConnection;

  /// Emits real-time, deduped network connectivity status updates.
  Stream<AppNetworkStatus> get onStatusChange;

  /// Sets a persistent override that forces network checks to return online.
  ///
  /// ### Why this exists (Premium Offline Play)
  /// Premium users are never shown offline gates, banners, or quota blocks.
  /// This override makes all bloc-level network checks pass, allowing
  /// Firestore write operations to proceed even when the device is offline.
  ///
  /// ### Why a custom queue isn't needed
  /// The Firestore SDK has **built-in offline persistence** on mobile
  /// (Android/iOS). When a premium user writes data while offline:
  /// 1. The SDK queues the write in its local SQLite cache.
  /// 2. When the device reconnects, the SDK automatically syncs.
  /// 3. Reads are served from the local cache (no stale data risk).
  ///
  /// Operations that truly require live network (Firebase Auth: delete account,
  /// sign out) are caught by [FirebaseFailureHandlerMixin] and surfaced as
  /// [NetworkFailure] → the user sees a clear "No internet" error message.
  void setPremiumOverride(bool isPremium);

  /// Synchronous snapshot of the current network connectivity status.
  AppNetworkStatus get currentStatus => AppNetworkStatus.online;

  /// Resolves true immediately if the device is currently detected as offline
  /// and does not have an active premium override.
  bool get isCurrentlyOffline => false;
}

/// Concrete high-performance implementation of the [NetworkInfo] contract.
///
/// Debounces transient startup/blip disconnections with an active probe before
/// declaring [AppNetworkStatus.offline], preventing false offline banner flashes
/// on app cold restart when the device is actually online.
class NetworkInfoImpl implements NetworkInfo {
  final InternetConnection _connectionChecker;
  final Duration _offlineGracePeriod;
  final StreamController<AppNetworkStatus> _statusController =
      StreamController<AppNetworkStatus>.broadcast();

  bool _isPremiumOverride = false;
  bool _isDisposed = false;
  int _generation = 0;
  AppNetworkStatus _currentStatus = AppNetworkStatus.online;
  StreamSubscription<InternetStatus>? _statusSubscription;
  Timer? _offlineConfirmTimer;

  NetworkInfoImpl(
    this._connectionChecker, {
    Duration offlineGracePeriod = const Duration(milliseconds: 1800),
  }) : _offlineGracePeriod = offlineGracePeriod {
    _statusSubscription = _connectionChecker.onStatusChange.listen(
      _handleRawStatus,
    );

    // Seed initial interface state without immediately flashing offline on
    // cold-start socket warmup.
    _connectionChecker.internetStatus
        .then(_handleRawStatus)
        .catchError((_) => _scheduleOfflineConfirmation());
  }

  void _handleRawStatus(InternetStatus status) {
    if (_isDisposed) return;
    if (status == InternetStatus.connected) {
      _generation++;
      _offlineConfirmTimer?.cancel();
      _offlineConfirmTimer = null;
      _setStatus(AppNetworkStatus.online);
    } else {
      _scheduleOfflineConfirmation();
    }
  }

  void _scheduleOfflineConfirmation() {
    if (_isDisposed || (_offlineConfirmTimer?.isActive ?? false)) return;
    final scheduledGen = _generation;
    _offlineConfirmTimer = Timer(_offlineGracePeriod, () async {
      _offlineConfirmTimer = null;
      if (_isDisposed || scheduledGen != _generation) return;

      var confirmedOnline = false;
      try {
        confirmedOnline = await _connectionChecker.hasInternetAccess.timeout(
          const Duration(seconds: 3),
          onTimeout: () => false,
        );
      } catch (_) {
        confirmedOnline = false;
      }

      if (_isDisposed || scheduledGen != _generation) return;
      _setStatus(
        confirmedOnline ? AppNetworkStatus.online : AppNetworkStatus.offline,
      );
    });
  }

  void _setStatus(AppNetworkStatus next) {
    if (_isDisposed) return;
    final changed = _currentStatus != next;
    _currentStatus = next;
    if (changed && !_statusController.isClosed) {
      _statusController.add(
        _isPremiumOverride ? AppNetworkStatus.online : next,
      );
    }
  }

  /// Cancels background status subscription and timers upon teardown.
  void dispose() {
    _isDisposed = true;
    _offlineConfirmTimer?.cancel();
    _offlineConfirmTimer = null;
    _statusSubscription?.cancel();
    _statusSubscription = null;
    if (!_statusController.isClosed) {
      _statusController.close();
    }
  }

  @override
  AppNetworkStatus get currentStatus =>
      _isPremiumOverride ? AppNetworkStatus.online : _currentStatus;

  @override
  bool get isCurrentlyOffline =>
      !_isPremiumOverride && _currentStatus == AppNetworkStatus.offline;

  @override
  void setPremiumOverride(bool isPremium) {
    _isPremiumOverride = isPremium;
    if (!_statusController.isClosed) {
      _statusController.add(currentStatus);
    }
  }

  @override
  Future<bool> get isConnected async {
    if (_isPremiumOverride) return true;
    try {
      // Defensive timeout protection: 3 seconds to gracefully handle
      // slow networks without freezing the UI.
      return await _connectionChecker.hasInternetAccess.timeout(
        const Duration(seconds: 3),
        onTimeout: () => false,
      );
    } catch (_) {
      return false; // Fail-safe fallback: treat any socket exception or timeout as offline
    }
  }

  @override
  Future<bool> get hasRealConnection async {
    try {
      // 1. Instant hardware-level interface check: if Wi-Fi / Cellular is off, return false immediately (0ms).
      final status = await _connectionChecker.internetStatus;
      if (status == InternetStatus.disconnected) {
        return false;
      }
      // 2. Active network probe with a fast 2.5-second timeout, bypassing _isPremiumOverride.
      return await _connectionChecker.hasInternetAccess.timeout(
        const Duration(milliseconds: 2500),
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<AppNetworkStatus> get onStatusChange {
    return Stream<AppNetworkStatus>.multi((controller) {
      if (_isDisposed) {
        controller.close();
        return;
      }
      if (currentStatus == AppNetworkStatus.offline) {
        controller.add(AppNetworkStatus.offline);
      }
      final sub = _statusController.stream.listen(
        (status) => controller.add(
          _isPremiumOverride ? AppNetworkStatus.online : status,
        ),
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = sub.cancel;
    }).distinct();
  }
}

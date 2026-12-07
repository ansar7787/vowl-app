import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/network/network_info.dart';

typedef AppCheckActivateFn = Future<void> Function();
typedef AppCheckAutoRefreshFn = Future<void> Function(bool enabled);
typedef AppCheckGetTokenFn = Future<String?> Function(bool forceRefresh);
typedef AppCheckDelayFn = Future<void> Function(Duration duration);
typedef AppCheckErrorReporter =
    void Function(Object error, StackTrace stackTrace, {String? reason});

/// Manages resilient Firebase App Check initialization at app boot with a 5s
/// activation timeout, background backoff retries, and online recovery.
class AppCheckService {
  static const Duration defaultBootTimeout = Duration(seconds: 5);
  static const Duration defaultTokenTimeout = Duration(seconds: 5);
  static const List<Duration> defaultRetryDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
  ];

  final AppCheckActivateFn _activate;
  final AppCheckAutoRefreshFn _setAutoRefreshEnabled;
  final AppCheckGetTokenFn _getToken;
  final AppCheckDelayFn _delay;
  final AppCheckErrorReporter? _onError;
  final Duration bootTimeout;
  final Duration tokenTimeout;
  final List<Duration> retryDelays;

  bool _isActivated = false;
  bool _hasToken = false;
  bool _isRetrying = false;
  bool _isDisposed = false;
  Future<bool>? _inFlightAttempt;
  StreamSubscription<AppNetworkStatus>? _connectivitySubscription;

  AppCheckService({
    AppCheckActivateFn? activate,
    AppCheckAutoRefreshFn? setAutoRefreshEnabled,
    AppCheckGetTokenFn? getToken,
    AppCheckDelayFn? delay,
    AppCheckErrorReporter? onError,
    this.bootTimeout = defaultBootTimeout,
    this.tokenTimeout = defaultTokenTimeout,
    this.retryDelays = defaultRetryDelays,
  }) : _activate = activate ?? _defaultActivate,
       _setAutoRefreshEnabled =
           setAutoRefreshEnabled ?? _defaultSetAutoRefreshEnabled,
       _getToken = getToken ?? _defaultGetToken,
       _delay = delay ?? Future<void>.delayed,
       _onError = onError ?? _defaultReportError;

  static Future<void> _defaultActivate() {
    return FirebaseAppCheck.instance.activate(
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  }

  static Future<void> _defaultSetAutoRefreshEnabled(bool enabled) {
    return FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(enabled);
  }

  static Future<String?> _defaultGetToken(bool forceRefresh) {
    return FirebaseAppCheck.instance.getToken(forceRefresh);
  }

  static void _defaultReportError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) {
    if (kDebugMode) {
      debugPrint('AppCheckService warning ($reason): $error');
      // Avoid polluting Crashlytics or spamming debug logs with stack traces
      // when an Android/iOS debug token has not been registered yet.
      return;
    }
    try {
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: reason ?? 'App Check activation/token warning',
      );
    } catch (_) {
      // Crashlytics may not yet be configured in unit tests or early failures.
    }
  }

  bool get isActivated => _isActivated;
  bool get isTokenReady => _isActivated && _hasToken;
  bool get isRetrying => _isRetrying;

  /// Initializes App Check at boot with [bootTimeout].
  ///
  /// Only provider activation blocks boot (up to [bootTimeout]) so subsequent
  /// Firebase SDK calls are protected without stalling app launch waiting on a
  /// network token exchange. Initial token warm-up and any needed backoff retries
  /// run asynchronously in the background.
  Future<bool> initializeAtBoot() async {
    if (_isDisposed) return false;
    final activated = await _attemptActivationOnly(timeout: bootTimeout);
    if (_isDisposed) return false;

    if (activated) {
      unawaited(ensureReady());
      return true;
    }

    unawaited(_scheduleBackgroundRetry());
    return false;
  }

  /// Ensures App Check is activated and holds a valid token, scheduling
  /// background retries if this attempt does not succeed.
  Future<bool> ensureReady() async {
    if (_isDisposed) return false;
    if (isTokenReady) return true;
    final ok = await _attemptActivationAndToken(timeout: tokenTimeout);
    if (!ok && !_isDisposed && !_isRetrying) {
      unawaited(_scheduleBackgroundRetry());
    }
    return ok;
  }

  /// Watches connectivity transitions so an offline boot automatically recovers
  /// once the device regains network connectivity.
  void attachConnectivityRecovery(Stream<AppNetworkStatus> statusStream) {
    if (_isDisposed || isTokenReady || _connectivitySubscription != null) {
      return;
    }
    _connectivitySubscription = statusStream.listen((status) {
      if (status == AppNetworkStatus.online && !isTokenReady && !_isDisposed) {
        unawaited(ensureReady());
      }
    });
  }

  Future<bool> _attemptActivationOnly({required Duration timeout}) async {
    if (_isActivated) return true;
    try {
      await _activate().timeout(timeout);
      _isActivated = true;
      try {
        await _setAutoRefreshEnabled(true);
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            'AppCheckService: setTokenAutoRefreshEnabled failed: $e',
          );
        }
      }
      return true;
    } catch (e, stack) {
      _onError?.call(
        e,
        stack,
        reason: 'App Check activation failed or timed out',
      );
      return false;
    }
  }

  Future<bool> _attemptActivationAndToken({required Duration timeout}) {
    final active = _inFlightAttempt;
    if (active != null) return active;

    final future = _runAttempt(timeout: timeout).whenComplete(() {
      _inFlightAttempt = null;
    });
    _inFlightAttempt = future;
    return future;
  }

  Future<bool> _runAttempt({required Duration timeout}) async {
    try {
      if (!_isActivated) {
        final activated = await _attemptActivationOnly(timeout: timeout);
        if (!activated) return false;
      }

      final token = await _getToken(false).timeout(tokenTimeout);
      if (token != null && token.trim().isNotEmpty) {
        _hasToken = true;
        await _cancelConnectivityWatch();
        return true;
      }

      _onError?.call(
        StateError('App Check returned an empty token'),
        StackTrace.current,
        reason: 'App Check returned empty token',
      );
      return false;
    } catch (e, stack) {
      _onError?.call(
        e,
        stack,
        reason: _isActivated
            ? 'App Check token fetch failed'
            : 'App Check activation failed or timed out',
      );
      return false;
    }
  }

  Future<void> _scheduleBackgroundRetry() async {
    if (_isRetrying || isTokenReady || _isDisposed) return;
    _isRetrying = true;
    try {
      for (final wait in retryDelays) {
        if (_isDisposed || isTokenReady) break;
        await _delay(wait);
        if (_isDisposed || isTokenReady) break;
        final ok = await _attemptActivationAndToken(timeout: tokenTimeout);
        if (ok) break;
      }
    } finally {
      _isRetrying = false;
    }
  }

  Future<void> _cancelConnectivityWatch() async {
    final sub = _connectivitySubscription;
    _connectivitySubscription = null;
    await sub?.cancel();
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _cancelConnectivityWatch();
  }
}

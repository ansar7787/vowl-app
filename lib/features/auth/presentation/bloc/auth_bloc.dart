import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:dartz/dartz.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/usecases/usecase.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/delete_account.dart';
import 'package:vowl/features/auth/domain/usecases/forgot_password.dart';
import 'package:vowl/features/auth/domain/usecases/get_current_user.dart';
import 'package:vowl/features/auth/domain/usecases/get_user_stream.dart';
import 'package:vowl/features/auth/domain/usecases/log_out.dart';
import 'package:vowl/features/auth/domain/usecases/reload_user.dart';
import 'package:vowl/features/auth/domain/usecases/send_email_verification.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/auth_error_handler.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/painting.dart' show imageCache;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/features/home/presentation/utils/home_vault_state.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/domain/usecases/update_user.dart';
import 'package:vowl/core/utils/offline_reward_sync_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';

// ============================================================================
// EVENTS
// ============================================================================

/// Base class for all authentication BLoC events.
abstract class AuthEvent extends Equatable {
  /// Const constructor for sub-classes.
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

/// Emitted by the internal user stream whenever the Firebase Auth state or
/// the Firestore profile changes.
class AuthUserChanged extends AuthEvent {
  final UserEntity? user;
  const AuthUserChanged(this.user);
  @override
  List<Object?> get props => [user];
}

/// Requests a sign-out from Firebase Auth (and Google provider if active).
class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Forces a Firebase Auth user reload and re-emits the updated user via the
/// stream. Used after email verification or profile changes.
class AuthReloadUser extends AuthEvent {
  const AuthReloadUser();
}

/// One-shot Firestore fetch of the current user profile. Prefer [AuthReloadUser]
/// for post-change refreshes.
class AuthRefreshUser extends AuthEvent {
  const AuthRefreshUser();
}

/// Optimistically marks a level as completed, unlocks the next level,
/// awards XP, coins, and stars in local memory before or while the backend
/// Firestore transaction executes.
/// Guarantees that map navigation, HUD currency, and profile stats react
/// with 0ms visual delay, 100% offline-compatible.
class AuthLevelCompletedOptimistic extends AuthEvent {
  final String gameType;
  final int level;
  final int xp;
  final int coins;
  final int stars;

  const AuthLevelCompletedOptimistic({
    required this.gameType,
    required this.level,
    this.xp = 0,
    this.coins = 0,
    this.stars = 0,
  });

  @override
  List<Object?> get props => [gameType, level, xp, coins, stars];
}

/// Optimistically marks a game phase ('learn', 'practice', 'mastery') completed
/// in local memory and cache so that map phase dots and phase routing update instantly.
class AuthPhaseCompleted extends AuthEvent {
  final String gameType;
  final int level;
  final String phase;

  const AuthPhaseCompleted({
    required this.gameType,
    required this.level,
    required this.phase,
  });

  @override
  List<Object?> get props => [gameType, level, phase];
}

/// Optimistically increments user coins and adds an entry to [coinHistory]
/// in local memory before or while the backend Firestore transaction executes.
/// Guarantees that HUD coin counters react instantly with 0ms visual delay.
class AuthCoinsAwardedOptimistic extends AuthEvent {
  final int amount;
  final String titleKey;
  final Map<String, dynamic>? params;

  const AuthCoinsAwardedOptimistic({
    required this.amount,
    required this.titleKey,
    this.params,
  });

  @override
  List<Object?> get props => [amount, titleKey, params];
}

/// Rolls back an optimistic coin grant if the backend transaction fails.
class AuthCoinsRollback extends AuthEvent {
  final int amount;

  const AuthCoinsRollback(this.amount);

  @override
  List<Object?> get props => [amount];
}

/// Optimistically decrements user hints in local memory and cache
/// before or while the backend Firestore transaction executes.
/// Guarantees 0ms UI responsiveness and zero loophole upon refresh.
class AuthHintConsumedOptimistic extends AuthEvent {
  const AuthHintConsumedOptimistic();

  @override
  List<Object?> get props => [];
}

/// Rolls back an optimistic hint consumption if the backend transaction fails.
class AuthHintRollback extends AuthEvent {
  const AuthHintRollback();

  @override
  List<Object?> get props => [];
}

/// Permanently deletes the authenticated user's account, Firestore document,
/// and all associated data.
class AuthDeleteAccountRequested extends AuthEvent {
  const AuthDeleteAccountRequested();
}

/// Dispatches a password-reset email for [email].
class AuthPasswordResetRequested extends AuthEvent {
  final String email;
  const AuthPasswordResetRequested(this.email);
  @override
  List<Object?> get props => [email];
}

/// Sends a verification email to the currently authenticated user's address.
/// The result is communicated via [AuthState.message]:
/// - success: `'auth.email_verification_sent'` (a localization key)
/// - failure: the raw [Failure.message]
class AuthSendEmailVerificationRequested extends AuthEvent {
  const AuthSendEmailVerificationRequested();
}

/// Internal event carrying an error observed on the underlying user stream.
/// Not dispatched by the presentation layer.
class AuthStreamErrorOccurred extends AuthEvent {
  const AuthStreamErrorOccurred();
}

/// Clears the transient [AuthState.message] so subsequent notifications or errors
/// are never suppressed by BlocListener equality checks.
class AuthClearMessage extends AuthEvent {
  const AuthClearMessage();
}

/// Persists updated account learning preferences (`appLocale`,
/// `translationTargetLang`, `ttsVoicePreset`, `hasCompletedWelcomeSetup`)
/// optimistically in memory/cache and differentially to Firestore.
class AuthUpdateUserPreferencesRequested extends AuthEvent {
  final String? appLocale;
  final String? translationTargetLang;
  final String? ttsVoicePreset;
  final bool? hasCompletedWelcomeSetup;
  final String? skillTier;
  final int? placementScore;
  final String? buddyNickname;
  final bool clearBuddyNickname;
  final String? buddyNicknameTargetMascotId;
  final String? vowlMascot;
  final int starterCoins;

  const AuthUpdateUserPreferencesRequested({
    this.appLocale,
    this.translationTargetLang,
    this.ttsVoicePreset,
    this.hasCompletedWelcomeSetup,
    this.skillTier,
    this.placementScore,
    this.buddyNickname,
    this.clearBuddyNickname = false,
    this.buddyNicknameTargetMascotId,
    this.vowlMascot,
    this.starterCoins = 0,
  });

  @override
  List<Object?> get props => [
    appLocale,
    translationTargetLang,
    ttsVoicePreset,
    hasCompletedWelcomeSetup,
    skillTier,
    placementScore,
    buddyNickname,
    clearBuddyNickname,
    buddyNicknameTargetMascotId,
    vowlMascot,
    starterCoins,
  ];
}

// ============================================================================
// STATE
// ============================================================================

/// Authentication status reflecting user session state.
enum AuthStatus {
  /// User is signed in with a valid session.
  authenticated,

  /// User is not signed in or session has expired.
  unauthenticated,

  /// Initial undetermined authentication state.
  unknown,

  /// User logout in progress.
  loggingOut,
}

/// State encapsulating active user authentication status and profile entity.
class AuthState extends Equatable {
  final AuthStatus status;
  final UserEntity? user;
  final String? message;
  final bool isEmailVerified;

  const AuthState._({
    this.status = AuthStatus.unknown,
    this.user,
    this.message,
    this.isEmailVerified = false,
  });

  const AuthState.unknown() : this._();

  /// [isEmailVerified] is always derived from [user] here, so every path
  /// that constructs an authenticated state — the live user-stream listener
  /// and the one-shot refresh — gets it for free. Previously this field was
  /// declared on [AuthState] but never actually set anywhere: every
  /// authenticated state kept it at its `false` default regardless of the
  /// user's real verification status, since callers only ever read it from
  /// `state.user?.isEmailVerified` while `state.isEmailVerified` quietly sat
  /// unused. Any code that *was* reading `state.isEmailVerified` directly
  /// (e.g. to gate a "please verify your email" banner) would have seen
  /// `false` forever, even for verified users.
  AuthState.authenticated(UserEntity user)
    : this._(
        status: AuthStatus.authenticated,
        user: user,
        isEmailVerified: user.isEmailVerified,
      );

  const AuthState.unauthenticated()
    : this._(status: AuthStatus.unauthenticated);

  /// Supports explicit [null] clearing of [message] via:
  /// `state.copyWith(message: () => null)`
  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    String? Function()? message,
    bool? isEmailVerified,
  }) {
    return AuthState._(
      status: status ?? this.status,
      user: user ?? this.user,
      message: message != null ? message() : this.message,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    );
  }

  @override
  List<Object?> get props => [status, user, message, isEmailVerified];
}

// ============================================================================
// BLOC
// ============================================================================

/// BLoC managing user authentication lifecycle, session state, and account events.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final GetUserStream _getUserStream;
  final LogOut _logOut;
  final ReloadUser _reloadUser;
  final DeleteAccount _deleteAccount;
  final ForgotPassword _forgotPassword;
  final GetCurrentUser _getCurrentUser;
  final SendEmailVerification _sendEmailVerification;
  final UpdateUser? _updateUser;
  final NetworkInfo _networkInfo;
  final AuthLocalDataSource _localDataSource;
  String? _lastCompletedOptimisticKey;
  DateTime? _lastCompletedOptimisticTime;
  String? _restoredPrefsForUserId;

  StreamSubscription<UserEntity?>? _userSubscription;

  /// Creates an [AuthBloc] instance with all required use cases and network services.
  AuthBloc({
    required GetUserStream getUserStream,
    required LogOut logOut,
    required ReloadUser reloadUser,
    required DeleteAccount deleteAccount,
    required ForgotPassword forgotPassword,
    required GetCurrentUser getCurrentUser,
    required SendEmailVerification sendEmailVerification,
    required NetworkInfo networkInfo,
    AuthLocalDataSource? localDataSource,
    UpdateUser? updateUser,
  }) : _getUserStream = getUserStream,
       _logOut = logOut,
       _reloadUser = reloadUser,
       _deleteAccount = deleteAccount,
       _forgotPassword = forgotPassword,
       _getCurrentUser = getCurrentUser,
       _sendEmailVerification = sendEmailVerification,
       _updateUser = updateUser,
       _networkInfo = networkInfo,
       _localDataSource = localDataSource ?? AuthLocalDataSourceImpl(),
       super(const AuthState.unknown()) {
    on<AuthUserChanged>(_onUserChanged);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthReloadUser>(_onReloadUser);
    on<AuthRefreshUser>(_onRefreshUser);
    on<AuthLevelCompletedOptimistic>(_onLevelCompletedOptimistic);
    on<AuthPhaseCompleted>(_onPhaseCompleted);
    on<AuthCoinsAwardedOptimistic>(_onCoinsAwardedOptimistic);
    on<AuthCoinsRollback>(_onCoinsRollback);
    on<AuthHintConsumedOptimistic>(_onHintConsumedOptimistic);
    on<AuthHintRollback>(_onHintRollback);
    on<AuthDeleteAccountRequested>(_onDeleteAccountRequested);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
    on<AuthSendEmailVerificationRequested>(_onSendEmailVerification);
    on<AuthStreamErrorOccurred>(_onStreamError);
    on<AuthClearMessage>(_onClearMessage);
    on<AuthUpdateUserPreferencesRequested>(_onUpdateUserPreferencesRequested);

    _userSubscription = _getUserStream().listen(
      (user) => add(AuthUserChanged(user)),
      // Previously `onError: (_) => const Right<Failure, void>(null)` — silently discarded every error from
      // the user stream with no logging and no signal to the UI. The
      // repository layer already filters out the one *expected* noisy case
      // (permission-denied immediately after logout) before it ever reaches
      // here, so anything that does arrive is a genuine, unexpected failure
      // worth knowing about. `onError` callbacks can't call `emit`
      // directly (only registered event handlers can), so this dispatches
      // an event instead, following the same pattern as the `onData` branch
      // right above it.
      onError: (_) => add(const AuthStreamErrorOccurred()),
    );
  }

  // ---------------------------------------------------------------------------
  // Handlers
  // ---------------------------------------------------------------------------

  Future<void> _onUserChanged(
    AuthUserChanged event,
    Emitter<AuthState> emit,
  ) async {
    // CRITICAL: When logout or account deletion is in progress, ignore incoming user stream
    // events (e.g. Firestore update snapshots from FCM token deletion). This prevents
    // premature dismissal of the LoadingOverlay before cleanup and sign-out finish.
    if (state.status == AuthStatus.loggingOut) {
      if (kDebugMode) {
        debugPrint('AuthBloc: ignoring user stream emission during logout.');
      }
      return;
    }

    _networkInfo.setPremiumOverride(event.user?.isPremium ?? false);

    if (event.user != null) {
      var user = event.user!;
      final current = state.user;
      if (current != null && current.id == user.id) {
        final reconciledUser = _reconcileUserProgression(
          remoteUser: user,
          currentUser: current,
        );
        final shouldRestorePrefs =
            (_restoredPrefsForUserId != user.id ||
                (!current.hasCompletedWelcomeSetup &&
                    reconciledUser.hasCompletedWelcomeSetup)) &&
            UserPreferencesSync.hasRestorableData(reconciledUser);
        if (shouldRestorePrefs) {
          await UserPreferencesSync.restoreFromUser(reconciledUser);
          _restoredPrefsForUserId = user.id;
        }
        _localDataSource.cacheUser(UserModel.fromEntity(reconciledUser));
        emit(AuthState.authenticated(reconciledUser));
        return;
      }
      // If no current in-memory user, check if disk cache has a non-empty displayName or email
      if (user.displayName == null || user.displayName!.trim().isEmpty) {
        try {
          final cached = await _localDataSource.getCachedUser();
          if (cached != null &&
              cached.id == user.id &&
              cached.displayName != null &&
              cached.displayName!.trim().isNotEmpty) {
            user = user.copyWith(displayName: cached.displayName);
          }
        } catch (_) {}
      }
      if (_restoredPrefsForUserId != user.id &&
          UserPreferencesSync.hasRestorableData(user)) {
        await UserPreferencesSync.restoreFromUser(user);
        _restoredPrefsForUserId = user.id;
      }
      if (!OnboardingService.hasCompletedAuthSessionCached) {
        unawaited(OnboardingService.markAuthSessionCompleted());
      }
      _localDataSource.cacheUser(UserModel.fromEntity(user));
      emit(AuthState.authenticated(user));

      // Reschedule notifications & sync FCM token for the active user session
      try {
        final firebaseUser = fb_auth.FirebaseAuth.instance.currentUser;
        if (firebaseUser != null && di.sl.isRegistered<NotificationService>()) {
          unawaited(di.sl<NotificationService>().onUserSignedIn(firebaseUser));
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            'AuthBloc: could not access FirebaseAuth on user sign-in: $e',
          );
        }
      }

      // Initialize user-scoped DailyWordsService progress
      try {
        if (di.sl.isRegistered<DailyWordsService>()) {
          unawaited(di.sl<DailyWordsService>().init(userId: user.id));
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('AuthBloc: DailyWordsService init failed: $e');
        }
      }
    } else {
      _restoredPrefsForUserId = null;
      if (state.user != null && di.sl.isRegistered<NotificationService>()) {
        try {
          unawaited(di.sl<NotificationService>().unregisterUserOnLogout());
        } catch (_) {}
      }
      emit(const AuthState.unauthenticated());
    }
  }

  void _onStreamError(
    AuthStreamErrorOccurred event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;
    if (kDebugMode) {
      debugPrint('AuthBloc: unexpected user-stream error.');
    }
    if (state.status == AuthStatus.unknown) {
      final result = await _getCurrentUser(NoParams());
      result.fold((_) => emit(const AuthState.unauthenticated()), (user) {
        if (user != null) {
          _networkInfo.setPremiumOverride(user.isPremium);
          _localDataSource.cacheUser(UserModel.fromEntity(user));
          emit(AuthState.authenticated(user));
        } else {
          emit(const AuthState.unauthenticated());
        }
      });
      return;
    }
    emit(state.copyWith(message: () => 'auth.stream_error'));
  }

  void _onClearMessage(AuthClearMessage event, Emitter<AuthState> emit) {
    emit(state.copyWith(message: () => null));
  }

  /// Clears all local session data that must not survive a user change.
  ///
  /// When [isAccountDeletion] is false (standard logout), user-scoped daily
  /// progression and workout completion keys are preserved in SharedPreferences
  /// so switching or re-authenticating with the same account does not cause
  /// daily completion data loss. When [isAccountDeletion] is true, all data is permanently purged.
  Future<void> _clearAllLocalData({bool isAccountDeletion = false}) async {
    // 1. Clear in-memory image cache immediately so stale profile photos / avatars
    // from the previous user don't flash on the next sign-in.
    imageCache.clear();
    imageCache.clearLiveImages();

    // 2. Clear SharedPreferences immediately while preserving device-scoped settings
    // and user-scoped sequence/daily keys.
    try {
      final prefs = await SharedPreferences.getInstance();

      final themeMode = prefs.getString('theme_mode');
      final isMidnight = prefs.getBool('is_midnight');
      final appLocale = prefs.getString('app_locale');
      final vowlAppLocale = prefs.getString('vowl_app_locale');
      final targetLanguage = prefs.getString('target_language');
      final soundEnabled = prefs.getBool('sound_enabled');
      final notificationsEnabled = prefs.getBool('notifications_enabled');
      final reduceComplexGestures = prefs.getBool('reduce_complex_gestures');
      final notificationCardDismissedTime = prefs.getInt(
        'notification_card_dismissed_time',
      );
      // Onboarding is device-scoped — users should never re-see the intro
      // carousel after sign-out or account deletion; only after data wipe.
      final onboardingComplete =
          (prefs.getBool(OnboardingService.prefsKeyHasSeenOnboarding) ??
              false) ||
          OnboardingService.isCompletedCached;
      final voiceDiscoverySeen = isAccountDeletion
          ? null
          : prefs.getBool(VoiceDiscoveryService.prefsKeyHasSeenVoiceDiscovery);
      final seenBadges = isAccountDeletion
          ? null
          : prefs.getStringList(FeatureBadgeService.prefsKeySeenBadges);
      // Accessibility & audio preferences are device-scoped, not user-scoped.
      final lowAnimationMode = prefs.getBool('low_animation_mode');
      final gameSoundsEnabled = prefs.getBool('game_sounds_enabled');
      final ttsVoicePreset = isAccountDeletion
          ? null
          : prefs.getString('tts_voice_preset');
      final ttsSpeedMultiplier = isAccountDeletion
          ? null
          : prefs.getDouble('tts_speed_multiplier');
      final ttsSlowPracticeMode = isAccountDeletion
          ? null
          : prefs.getBool('tts_slow_practice_mode');

      // Preserve user-scoped sequence and daily progress keys on normal logout
      final userScopedStrings = <String, String>{};
      final userScopedInts = <String, int>{};
      final userScopedBools = <String, bool>{};
      final userScopedStringLists = <String, List<String>>{};

      const unscopedDailyKeys = <String>{
        'daily_words_current_day',
        'daily_words_completed_day',
        'daily_words_last_open_date',
        'daily_words_last_completed_date',
        'daily_words_bank',
        'daily_words_streak',
        'daily_words_longest_streak',
        'daily_words_total_learned',
        'daily_words_unlocked_date',
        'daily_words_unlocked_cap',
      };
      if (!isAccountDeletion) {
        for (final key in prefs.getKeys()) {
          if (unscopedDailyKeys.contains(key)) continue;
          if (key.startsWith('vowl_sequence_') ||
              key.startsWith('daily_words_') ||
              key.startsWith('scan_') ||
              key.startsWith('photo_')) {
            final val = prefs.get(key);
            if (val is String) {
              userScopedStrings[key] = val;
            } else if (val is int) {
              userScopedInts[key] = val;
            } else if (val is bool) {
              userScopedBools[key] = val;
            } else if (val is List<String>) {
              userScopedStringLists[key] = val;
            } else if (val is List) {
              userScopedStringLists[key] = val
                  .map((e) => e.toString())
                  .toList();
            }
          }
        }
      }

      await prefs.clear();
      await PreAuthOnboardingCache.clear();

      if (themeMode != null) {
        await prefs.setString('theme_mode', themeMode);
      }
      if (isMidnight != null) {
        await prefs.setBool('is_midnight', isMidnight);
      }
      if (appLocale != null) {
        await prefs.setString('app_locale', appLocale);
      }
      if (vowlAppLocale != null) {
        await prefs.setString('vowl_app_locale', vowlAppLocale);
      }
      if (targetLanguage != null) {
        await prefs.setString('target_language', targetLanguage);
      }
      if (soundEnabled != null) {
        await prefs.setBool('sound_enabled', soundEnabled);
      }
      if (notificationsEnabled != null) {
        await prefs.setBool('notifications_enabled', notificationsEnabled);
      }
      if (reduceComplexGestures != null) {
        await prefs.setBool('reduce_complex_gestures', reduceComplexGestures);
      }
      if (notificationCardDismissedTime != null) {
        await prefs.setInt(
          'notification_card_dismissed_time',
          notificationCardDismissedTime,
        );
      }
      if (onboardingComplete) {
        await prefs.setBool(OnboardingService.prefsKeyHasSeenOnboarding, true);
        // Keep the in-memory cache in sync so the router redirect never
        // flickers to the onboarding page during this session either.
        OnboardingService.refreshCacheFromValue(true);
      }
      // Preserve auth-session flag on both Sign Out and Account Deletion so
      // AppRouter lands cleanly on /login instead of replaying WelcomeSetup.
      await prefs.setBool(OnboardingService.prefsKeyHasCompletedAuthSession, true);
      OnboardingService.refreshAuthSessionCacheFromValue(true);
      WelcomeSetupService.refreshCacheFromValue(false);
      if (voiceDiscoverySeen != null) {
        await prefs.setBool(
          VoiceDiscoveryService.prefsKeyHasSeenVoiceDiscovery,
          voiceDiscoverySeen,
        );
        VoiceDiscoveryService.refreshCacheFromValue(voiceDiscoverySeen);
      } else {
        VoiceDiscoveryService.refreshCacheFromValue(false);
      }
      if (seenBadges != null) {
        await prefs.setStringList(
          FeatureBadgeService.prefsKeySeenBadges,
          seenBadges,
        );
      } else {
        await FeatureBadgeService.loadCached();
      }
      if (lowAnimationMode != null) {
        await prefs.setBool('low_animation_mode', lowAnimationMode);
      }
      if (gameSoundsEnabled != null) {
        await prefs.setBool('game_sounds_enabled', gameSoundsEnabled);
      }
      if (ttsVoicePreset != null) {
        await prefs.setString(
          TtsVoiceHelper.prefsKeyVoicePreset,
          ttsVoicePreset,
        );
      } else if (isAccountDeletion) {
        TtsVoiceHelper.invalidatePresetCache();
      }
      if (ttsSpeedMultiplier != null) {
        await prefs.setDouble(
          TtsVoiceHelper.prefsKeySpeedMultiplier,
          ttsSpeedMultiplier,
        );
      }
      if (ttsSlowPracticeMode != null) {
        await prefs.setBool(
          TtsVoiceHelper.prefsKeySlowPracticeMode,
          ttsSlowPracticeMode,
        );
      }
      if (isAccountDeletion) {
        TtsVoiceHelper.invalidateVoiceStudioCache();
      }

      // Restore user-scoped entries on normal logout
      if (!isAccountDeletion) {
        for (final entry in userScopedStrings.entries) {
          await prefs.setString(entry.key, entry.value);
        }
        for (final entry in userScopedInts.entries) {
          await prefs.setInt(entry.key, entry.value);
        }
        for (final entry in userScopedBools.entries) {
          await prefs.setBool(entry.key, entry.value);
        }
        for (final entry in userScopedStringLists.entries) {
          await prefs.setStringList(entry.key, entry.value);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthBloc: SharedPreferences cleanup failed: $e');
      }
    }

    // 3. Reset in-memory DailyWords & Daily Vault state so progress never leaks across accounts
    HomeVaultState.reset();
    try {
      if (di.sl.isRegistered<DailyWordsService>()) {
        if (isAccountDeletion) {
          await di.sl<DailyWordsService>().reset();
        } else {
          di.sl<DailyWordsService>().resetInMemory();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthBloc: DailyWordsService reset failed: $e');
      }
    }

    // 4. Unbind the device push token from Firestore and cancel scheduled local
    // notifications so notifications from this account never fire for the NEXT user.
    try {
      await di.sl<NotificationService>().unregisterUserOnLogout();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AuthBloc: notification cleanup failed: $e');
      }
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;

    // Immediately emit loggingOut status so LoadingOverlay renders instantly
    // across all screens (Profile, Settings, and global app shell).
    emit(state.copyWith(status: AuthStatus.loggingOut));

    // C-01: Network check — must have real physical internet connection to logout.
    // Prevents permanent data loss of any offline progress and avoids hanging.
    if (!(await _networkInfo.hasRealConnection)) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          message: () => AuthErrorHandler.getKey('network-unreachable'),
        ),
      );
      return; // Block logout entirely to protect offline data
    }

    try {
      // Defensive timeout on local data cleanup (max 4 seconds)
      await _clearAllLocalData(isAccountDeletion: false).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          if (kDebugMode) {
            debugPrint('AuthBloc: Local cleanup timed out on logout');
          }
        },
      );

      // Defensive timeout on auth logout (max 5 seconds)
      final result = await _logOut(const NoParams()).timeout(
        const Duration(seconds: 5),
        onTimeout: () => Right(null), // Best-effort logout
      );

      result.fold(
        (failure) {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              message: () => AuthErrorHandler.getKey(failure.message),
            ),
          );
        },
        (_) {
          emit(const AuthState.unauthenticated());
        },
      );
    } catch (e) {
      if (kDebugMode) debugPrint('AuthBloc: Logout encountered error: $e');
      emit(const AuthState.unauthenticated());
    }
  }

  Future<void> _onReloadUser(
    AuthReloadUser event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;
    await _reloadUser(const NoParams());
    // The user stream subscription receives the updated auth state
    // automatically — no explicit emit required here.
  }

  Future<void> _onRefreshUser(
    AuthRefreshUser event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;
    final result = await _getCurrentUser(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(message: () => AuthErrorHandler.getKey(failure.message)),
      ),
      (user) {
        if (user != null) {
          final current = state.user;
          if (current != null && current.id == user.id) {
            final reconciledUser = _reconcileUserProgression(
              remoteUser: user,
              currentUser: current,
            );
            _localDataSource.cacheUser(UserModel.fromEntity(reconciledUser));
            emit(AuthState.authenticated(reconciledUser));
            return;
          }
          _localDataSource.cacheUser(UserModel.fromEntity(user));
          emit(AuthState.authenticated(user));
        }
      },
    );
  }

  /// Harmonizes a fresh remote user snapshot with any optimistic in-memory progression.
  /// Guarantees that in-flight or lagging Firestore snapshots can NEVER revert or relock
  /// completed levels or active progression nodes.
  ///
  /// FIX (CRITICAL — DATA REGRESSION): Previously only protected [completedLevels]
  /// and [unlockedLevels]. When a Firestore write was silently rejected by security
  /// rules (e.g. missing lastRewardTimestamp), the next snapshot carried stale values
  /// for [coins], [totalExp], and [starRatings], snapping the UI back
  /// to old data. Now also takes the maximum of those numeric/map fields so that
  /// in-session progress is never visually reverted by a lagging snapshot.
  UserEntity _reconcileUserProgression({
    required UserEntity remoteUser,
    required UserEntity currentUser,
  }) {
    // ---- Completed levels: union of both sets ----
    final mergedCompleted = Map<String, List<int>>.from(
      remoteUser.completedLevels.map((k, v) => MapEntry(k, List<int>.from(v))),
    );
    currentUser.completedLevels.forEach((k, v) {
      final existing = mergedCompleted[k] ?? <int>[];
      final combined = {...existing, ...v}.toList()..sort();
      mergedCompleted[k] = combined;
    });

    // ---- Unlocked levels: take the higher value per category ----
    final mergedUnlocked = Map<String, int>.from(remoteUser.unlockedLevels);
    currentUser.unlockedLevels.forEach((k, v) {
      final existing = mergedUnlocked[k] ?? 1;
      mergedUnlocked[k] = math.max(existing, v);
    });

    // ---- Star ratings: take the higher star count per level per category ----
    final mergedStarRatings = remoteUser.starRatings.map(
      (k, v) => MapEntry(k, Map<String, int>.from(v)),
    );
    currentUser.starRatings.forEach((category, levels) {
      final existing = mergedStarRatings[category] ?? <String, int>{};
      levels.forEach((levelKey, stars) {
        final existingStars = existing[levelKey] ?? 0;
        existing[levelKey] = math.max(existingStars, stars);
      });
      mergedStarRatings[category] = existing;
    });

    // ---- XP: XP is strictly monotonic, so preserve highest in-memory progress ----
    final reconciledTotalExp = math.max(
      remoteUser.totalExp,
      currentUser.totalExp,
    );

    // Currency balance ([coins]):
    // If there are un-synced offline rewards in the queue, protect the offline-earned
    // coins from being wiped by an older server snapshot.
    // When no offline rewards are pending (normal online operation), [remoteUser.coins]
    // is authoritative so coin purchases/spending deduct accurately.
    final pendingCoins = di.sl.isRegistered<OfflineRewardSyncService>()
        ? di.sl<OfflineRewardSyncService>().totalPendingCoins
        : 0;

    final int reconciledCoins;
    if (pendingCoins > 0) {
      reconciledCoins = math.max(
        currentUser.coins,
        remoteUser.coins + pendingCoins,
      );
    } else {
      reconciledCoins = remoteUser.coins;
    }

    // ---- Identity (Name & Photo): Never let a minimal/stale snapshot wipe them ----
    final reconciledDisplayName =
        (remoteUser.displayName != null &&
            remoteUser.displayName!.trim().isNotEmpty)
        ? remoteUser.displayName
        : currentUser.displayName;
    final reconciledPhotoUrl =
        (remoteUser.photoUrl != null && remoteUser.photoUrl!.trim().isNotEmpty)
        ? remoteUser.photoUrl
        : currentUser.photoUrl;

    return remoteUser.copyWith(
      displayName: reconciledDisplayName,
      photoUrl: reconciledPhotoUrl,
      isEmailVerified:
          remoteUser.isEmailVerified || currentUser.isEmailVerified,
      hasCompletedWelcomeSetup:
          remoteUser.hasCompletedWelcomeSetup ||
          currentUser.hasCompletedWelcomeSetup,
      appLocale: currentUser.appLocale ?? remoteUser.appLocale,
      translationTargetLang:
          currentUser.translationTargetLang ??
          remoteUser.translationTargetLang,
      ttsVoicePreset: currentUser.ttsVoicePreset ?? remoteUser.ttsVoicePreset,
      skillTier: remoteUser.skillTier ?? currentUser.skillTier,
      placementScore: remoteUser.placementScore ?? currentUser.placementScore,
      buddyNickname:
          (remoteUser.buddyNickname != null &&
              remoteUser.buddyNickname!.trim().isNotEmpty)
          ? remoteUser.buddyNickname
          : currentUser.buddyNickname,
      buddyNicknames: remoteUser.buddyNicknames.isNotEmpty
          ? remoteUser.buddyNicknames
          : (!remoteUser.hasCompletedWelcomeSetup
                ? currentUser.buddyNicknames
                : remoteUser.buddyNicknames),
      vowlMascot:
          (remoteUser.vowlMascot != null &&
              remoteUser.vowlMascot!.trim().isNotEmpty)
          ? remoteUser.vowlMascot
          : currentUser.vowlMascot,
      completedLevels: mergedCompleted,
      unlockedLevels: mergedUnlocked,
      starRatings: mergedStarRatings,
      totalExp: reconciledTotalExp,
      coins: reconciledCoins,
    );
  }

  void _onLevelCompletedOptimistic(
    AuthLevelCompletedOptimistic event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;

    final completedLevels = Map<String, List<int>>.from(
      currentUser.completedLevels.map((k, v) => MapEntry(k, List<int>.from(v))),
    );
    final categoryCompleted = List<int>.from(
      completedLevels[event.gameType] ?? <int>[],
    );
    final bool isReplay = categoryCompleted.contains(event.level);
    if (!isReplay) {
      categoryCompleted.add(event.level);
      categoryCompleted.sort();
      completedLevels[event.gameType] = categoryCompleted;
    }

    final unlockedLevels = Map<String, int>.from(currentUser.unlockedLevels);
    final currentUnlocked = unlockedLevels[event.gameType] ?? 1;
    if (event.level >= currentUnlocked) {
      if (event.level < 10 || currentUser.isPremium) {
        final maxLevels = CurriculumManifest.getLevels(event.gameType);
        unlockedLevels[event.gameType] = math.min(maxLevels, event.level + 1);
      }
    }

    // Deduplication check: Avoid double-crediting if called multiple times in rapid succession
    final key = '${event.gameType}_${event.level}';
    final now = DateTime.now();
    final bool isDuplicate = _lastCompletedOptimisticKey == key &&
        _lastCompletedOptimisticTime != null &&
        now.difference(_lastCompletedOptimisticTime!) < const Duration(seconds: 2);

    // Star ratings
    final starRatings = currentUser.starRatings.map(
      (k, v) => MapEntry(k, Map<String, int>.from(v)),
    );
    if (event.stars > 0) {
      final categoryStars = Map<String, int>.from(
        starRatings[event.gameType] ?? <String, int>{},
      );
      final currentStars = categoryStars[event.level.toString()] ?? 0;
      if (event.stars > currentStars) {
        categoryStars[event.level.toString()] = event.stars;
        starRatings[event.gameType] = categoryStars;
      }
    }

    // XP calculation
    var finalXp = 0;
    if (event.xp > 0 && !isDuplicate) {
      var xpMultiplier = 1.0;
      if (currentUser.hasPermanentXPBoost) {
        xpMultiplier *= UserGameConstants.kPermanentXpBoostMultiplier;
      }
      if (currentUser.isDoubleXPActive) {
        xpMultiplier *= UserGameConstants.kDoubleXpMultiplier;
      }
      final baseXp = isReplay
          ? (event.xp * UserGameConstants.kReplayXpFraction)
          : event.xp.toDouble();
      finalXp = (baseXp * xpMultiplier).round();
    }

    // Coin calculation
    var finalCoins = 0;
    if (event.coins > 0 && !isDuplicate && !isReplay) {
      if (currentUser.isPremium) {
        finalCoins = event.coins * 3;
      } else if (currentUser.level >= 100) {
        finalCoins = event.coins * 2;
      } else {
        finalCoins = event.coins;
      }
    }

    // Coin ledger history
    var updatedCoinHistory = currentUser.coinHistory;
    if (finalCoins > 0) {
      updatedCoinHistory = CoinLedgerHelper.recordEntry(
        currentUser.coinHistory,
        titleKey: 'coin_history.quest_reward',
        amount: finalCoins,
        isEarned: true,
        params: {'gameType': event.gameType},
      );
    }

    // Daily XP history
    final dailyHistory = Map<String, int>.from(currentUser.dailyXpHistory);
    if (finalXp > 0) {
      final todayKey =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      dailyHistory[todayKey] = (dailyHistory[todayKey] ?? 0) + finalXp;
    }

    _lastCompletedOptimisticKey = key;
    _lastCompletedOptimisticTime = now;

    // Phase progress: Mark all 3 phases complete only for active 3-phase games
    Map<String, Map<String, Set<String>>>? updatedPhaseProgress;
    if (QuestRegistry.isPhasedGame(event.gameType)) {
      updatedPhaseProgress = Map<String, Map<String, Set<String>>>.from(
        currentUser.phaseProgress.map(
          (k, v) => MapEntry(
            k,
            Map<String, Set<String>>.from(
              v.map((lk, lv) => MapEntry(lk, Set<String>.from(lv))),
            ),
          ),
        ),
      );
      final gamePhases = Map<String, Set<String>>.from(
        updatedPhaseProgress[event.gameType] ?? {},
      );
      final levelPhases = Set<String>.from(
        gamePhases[event.level.toString()] ?? {},
      );
      levelPhases.addAll({'learn', 'practice', 'mastery'});
      gamePhases[event.level.toString()] = levelPhases;
      updatedPhaseProgress[event.gameType] = gamePhases;
    }

    final updatedUser = currentUser.copyWith(
      completedLevels: completedLevels,
      unlockedLevels: unlockedLevels,
      starRatings: starRatings,
      totalExp: currentUser.totalExp + finalXp,
      coins: currentUser.coins + finalCoins,
      coinHistory: updatedCoinHistory,
      dailyXpHistory: dailyHistory,
      phaseProgress: updatedPhaseProgress ?? currentUser.phaseProgress,
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  void _onPhaseCompleted(
    AuthPhaseCompleted event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;

    final updatedPhaseProgress = Map<String, Map<String, Set<String>>>.from(
      currentUser.phaseProgress.map(
        (k, v) => MapEntry(
          k,
          Map<String, Set<String>>.from(
            v.map((lk, lv) => MapEntry(lk, Set<String>.from(lv))),
          ),
        ),
      ),
    );

    final gamePhases = Map<String, Set<String>>.from(
      updatedPhaseProgress[event.gameType] ?? {},
    );
    final levelPhases = Set<String>.from(
      gamePhases[event.level.toString()] ?? {},
    );

    levelPhases.add(event.phase);
    gamePhases[event.level.toString()] = levelPhases;
    updatedPhaseProgress[event.gameType] = gamePhases;

    final updatedUser = currentUser.copyWith(
      phaseProgress: updatedPhaseProgress,
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  void _onCoinsAwardedOptimistic(
    AuthCoinsAwardedOptimistic event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;

    final updatedHistory = CoinLedgerHelper.recordEntry(
      currentUser.coinHistory,
      titleKey: event.titleKey,
      amount: event.amount,
      isEarned: event.amount > 0,
      params: event.params,
    );

    final updatedUser = currentUser.copyWith(
      coins: math.max(0, currentUser.coins + event.amount),
      coinHistory: updatedHistory,
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  void _onCoinsRollback(
    AuthCoinsRollback event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;

    final rolledBackHistory = currentUser.coinHistory.isNotEmpty
        ? currentUser.coinHistory.sublist(1)
        : currentUser.coinHistory;

    final updatedUser = currentUser.copyWith(
      coins: math.max(0, currentUser.coins - event.amount),
      coinHistory: rolledBackHistory,
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  void _onHintConsumedOptimistic(
    AuthHintConsumedOptimistic event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;
    if (currentUser.isPremium) return; // Premium accounts enjoy unlimited hints

    final updatedUser = currentUser.copyWith(
      hintCount: math.max(0, currentUser.hintCount - 1),
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  void _onHintRollback(
    AuthHintRollback event,
    Emitter<AuthState> emit,
  ) {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;
    if (currentUser.isPremium) return;

    final updatedUser = currentUser.copyWith(
      hintCount: currentUser.hintCount + 1,
    );

    _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    emit(AuthState.authenticated(updatedUser));
  }

  Future<void> _onDeleteAccountRequested(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;

    // Immediately emit loggingOut status so LoadingOverlay renders instantly
    // across all screens (Settings, dialogs, and global app shell).
    emit(state.copyWith(status: AuthStatus.loggingOut));

    // C-01: Network check — account deletion requires true internet connection
    if (!(await _networkInfo.hasRealConnection)) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          message: () => AuthErrorHandler.getKey('network-unreachable'),
        ),
      );
      return;
    }

    try {
      // C-03: Clear ALL local data with defensive timeout (max 4 seconds)
      await _clearAllLocalData(isAccountDeletion: true).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          if (kDebugMode) {
            debugPrint('AuthBloc: Local cleanup timed out on delete');
          }
        },
      );

      final Future<Either<Failure, void>> deleteFuture = _deleteAccount(
        const NoParams(),
      );
      final result = await deleteFuture.timeout(
        const Duration(seconds: 10),
        onTimeout: () =>
            Left<Failure, void>(const AuthFailure('network-unreachable')),
      );

      await result.fold(
        (failure) async {
          if (failure.message == 'requires-recent-login') {
            await _logOut(
              const NoParams(),
            ).timeout(const Duration(seconds: 4), onTimeout: () => Right(null));
            emit(
              state.copyWith(
                status: AuthStatus.unauthenticated,
                message: () => 'settings_dialogs.requires_recent_login_delete',
              ),
            );
          } else {
            emit(
              state.copyWith(
                status: AuthStatus.authenticated,
                message: () => AuthErrorHandler.getKey(failure.message),
              ),
            );
          }
        },
        (_) async {
          await _logOut(
            const NoParams(),
          ).timeout(const Duration(seconds: 4), onTimeout: () => Right(null));
          emit(
            state.copyWith(
              status: AuthStatus.unauthenticated,
              message: () => 'settings_dialogs.account_deleted_success',
            ),
          );
        },
      );
    } catch (e) {
      if (kDebugMode) debugPrint('AuthBloc: Delete account error: $e');
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          message: () => AuthErrorHandler.getKey('network-unreachable'),
        ),
      );
    }
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (!(await _networkInfo.isConnected)) {
      emit(
        state.copyWith(
          message: () => AuthErrorHandler.getKey('network-unreachable'),
        ),
      );
      return;
    }
    final result = await _forgotPassword(event.email);
    result.fold(
      (failure) => emit(
        state.copyWith(message: () => AuthErrorHandler.getKey(failure.message)),
      ),
      (_) => emit(state.copyWith(message: () => 'auth.password_reset_sent')),
    );
  }

  /// Sends a verification email to the currently authenticated user.
  Future<void> _onSendEmailVerification(
    AuthSendEmailVerificationRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (!(await _networkInfo.isConnected)) {
      emit(
        state.copyWith(
          message: () => AuthErrorHandler.getKey('network-unreachable'),
        ),
      );
      return;
    }
    final result = await _sendEmailVerification(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(message: () => AuthErrorHandler.getKey(failure.message)),
      ),
      (_) =>
          emit(state.copyWith(message: () => 'auth.email_verification_sent')),
    );
  }

  Future<void> _onUpdateUserPreferencesRequested(
    AuthUpdateUserPreferencesRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loggingOut) return;
    final currentUser = state.user;
    if (currentUser == null) return;

    final nextLocale = event.appLocale ?? currentUser.appLocale;
    final nextTargetLang =
        event.translationTargetLang ?? currentUser.translationTargetLang;
    final nextVoicePreset = event.ttsVoicePreset ?? currentUser.ttsVoicePreset;
    final nextSetupDone =
        event.hasCompletedWelcomeSetup ?? currentUser.hasCompletedWelcomeSetup;
    final nextSkillTier = event.skillTier ?? currentUser.skillTier;
    final nextPlacementScore =
        event.placementScore ?? currentUser.placementScore;
    final nextVowlMascot = event.vowlMascot ?? currentUser.vowlMascot;
    final hasNicknameUpdate =
        event.clearBuddyNickname || event.buddyNickname != null;
    final nextBuddyNicknames = hasNicknameUpdate
        ? currentUser.updatedBuddyNicknames(
            mascotId: event.buddyNicknameTargetMascotId ?? nextVowlMascot,
            nickname: event.clearBuddyNickname ? null : event.buddyNickname,
          )
        : currentUser.buddyNicknames;
    final nextBuddyNickname = hasNicknameUpdate
        ? null
        : currentUser.buddyNickname;
    final hasStarterBonusEntry = currentUser.coinHistory.any(
      (txn) => txn['titleKey'] == 'coin_history.egg_hatch_starter_bonus',
    );
    final canCreditStarterCoins =
        event.starterCoins > 0 &&
        !currentUser.hasCompletedWelcomeSetup &&
        currentUser.totalExp == 0 &&
        currentUser.totalLevelsCompleted == 0 &&
        !hasStarterBonusEntry;
    final safeStarterCoins = canCreditStarterCoins
        ? event.starterCoins.clamp(0, 250)
        : 0;

    if (nextLocale == currentUser.appLocale &&
        nextTargetLang == currentUser.translationTargetLang &&
        nextVoicePreset == currentUser.ttsVoicePreset &&
        nextSetupDone == currentUser.hasCompletedWelcomeSetup &&
        nextSkillTier == currentUser.skillTier &&
        nextPlacementScore == currentUser.placementScore &&
        nextBuddyNickname == currentUser.buddyNickname &&
        mapEquals(nextBuddyNicknames, currentUser.buddyNicknames) &&
        nextVowlMascot == currentUser.vowlMascot &&
        safeStarterCoins == 0) {
      return;
    }

    final updatedCoins = safeStarterCoins > 0
        ? currentUser.coins + safeStarterCoins
        : currentUser.coins;
    final updatedCoinHistory = safeStarterCoins > 0
        ? CoinLedgerHelper.recordEntry(
            currentUser.coinHistory,
            titleKey: 'coin_history.egg_hatch_starter_bonus',
            amount: safeStarterCoins,
            isEarned: true,
            params: {'tier': ?nextSkillTier},
          )
        : currentUser.coinHistory;

    final updatedUser = currentUser.copyWith(
      appLocale: nextLocale,
      translationTargetLang: nextTargetLang,
      ttsVoicePreset: nextVoicePreset,
      hasCompletedWelcomeSetup: nextSetupDone,
      skillTier: nextSkillTier,
      placementScore: nextPlacementScore,
      buddyNickname: nextBuddyNickname,
      buddyNicknames: nextBuddyNicknames,
      vowlMascot: nextVowlMascot,
      coins: updatedCoins,
      coinHistory: updatedCoinHistory,
    );
    _restoredPrefsForUserId = currentUser.id;
    emit(AuthState.authenticated(updatedUser));

    final updateUser = _updateUser;
    if (updateUser != null) {
      // Important: invoke updateUser BEFORE overwriting local cache so
      // UserRepositoryImpl.updateUser can diff against the prior cached doc;
      // updateUser caches the model itself on success.
      Either<Failure, void> result;
      try {
        result = await updateUser(
          UpdateUserParams(user: updatedUser),
        ).timeout(const Duration(seconds: 4));
      } catch (_) {
        result = const Left<Failure, void>(
          ServerFailure('update-user-timeout'),
        );
      }
      if (result.isLeft()) {
        await _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
      }
    } else {
      await _localDataSource.cacheUser(UserModel.fromEntity(updatedUser));
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}

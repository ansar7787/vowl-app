import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:google_sign_in/google_sign_in.dart' as gsignin;
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/auth_verification_helper.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';

/// Data source interface handling direct backend network API integrations for
/// authentication.
///
/// All methods throw raw [FirebaseAuthException] or [FirebaseException] on
/// failure; translation into typed [Failure] domain objects is the
/// responsibility of the repository layer.
abstract class AuthRemoteDataSource {
  /// Creates a new Firebase Auth account, sets the display name, and
  /// provisions the initial Firestore user document.
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  });

  /// Signs in with email/password and returns the **full** user profile
  /// fetched from Firestore (not just the auth credential fields).
  Future<UserModel> logInWithEmail({
    required String email,
    required String password,
  });

  /// Initiates a Google Sign-In flow and provisions a Firestore document for
  /// first-time Google users. Returns true if the user is new.
  Future<bool> logInWithGoogle();

  /// Signs out from Firebase Auth and, best-effort, from the Google provider.
  Future<void> logOut();
}

/// Concrete implementation of [AuthRemoteDataSource] utilizing Firebase Auth,
/// Firestore, and Google Sign-In.
///
/// All dependencies are fully injectable for test isolation.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  final gsignin.GoogleSignIn _googleSignIn;
  final FirebaseFirestore _firestore;

  /// Creates an [AuthRemoteDataSourceImpl] instance.
  AuthRemoteDataSourceImpl({
    FirebaseAuth? firebaseAuth,
    gsignin.GoogleSignIn? googleSignIn,
    FirebaseFirestore? firestore,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? gsignin.GoogleSignIn.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  // ---------------------------------------------------------------------------
  // signUp
  // ---------------------------------------------------------------------------

  @override
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      // Firebase Auth's own contract is that `user` is non-null on a
      // successful create call — this only trips if that contract is ever
      // violated (SDK bug, mocked test double, etc). Throwing a typed
      // FirebaseAuthException here (instead of letting a bare null-check
      // fail) keeps it flowing through the same handleFirebaseException
      // mapping every other failure in this app goes through, rather than
      // surfacing as an unrelated "Null check operator used on a null
      // value" message if it's ever displayed or logged.
      throw FirebaseAuthException(
        code: 'null-user-after-create',
        message: 'Firebase returned no user after account creation.',
      );
    }

    // Persist the display name in Firebase Auth for downstream consumers
    // (e.g., profile screens that read from FirebaseAuth.currentUser).
    await firebaseUser.updateDisplayName(name);
    try {
      await firebaseUser.reload();
    } catch (_) {}

    final currentFirebaseUser = _firebaseAuth.currentUser ?? firebaseUser;

    // Force auth token refresh across platform channels before Firestore checks security rules
    try {
      await currentFirebaseUser.getIdToken(true);
    } catch (_) {}

    final newUser = await _buildProvisionedNewUser(
      uid: currentFirebaseUser.uid,
      email: email,
      displayName: name,
      photoUrl: currentFirebaseUser.photoURL,
      isEmailVerified: currentFirebaseUser.emailVerified,
    );

    // Resilient provisioning: attempt write with retries so token propagation
    // across native platform channels is given time to sync to Firestore.
    // Use SetOptions(merge: true) and omit null fcmToken so any token previously
    // written by NotificationService on app boot is cleanly preserved.
    final map = newUser.toMap();
    if (map['fcmToken'] == null) {
      map.remove('fcmToken');
    }
    final tzOffsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
    map['lastRewardTimestamp'] = FieldValue.serverTimestamp();
    map['timeZoneOffsetMinutes'] = tzOffsetMinutes;
    map['reminderUtcHour'] = UserGameConstants.computeReminderUtcHour(
      tzOffsetMinutes,
    );
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        await _firestore
            .collection('users')
            .doc(newUser.id)
            .set(map, SetOptions(merge: true));
        if (PreAuthOnboardingCache.hasPendingSyncData) {
          await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
        }
        break;
      } catch (e, stack) {
        if (attempt == 3) {
          di.sl<AppLogger>().error(
            'AuthRemoteDataSource: Firestore provisioning write after signUp failed after 3 attempts: $e',
            error: e,
            stackTrace: stack,
            tag: 'AuthRemoteDataSource',
          );
          // Firebase Auth user was already created successfully. Do not block
          // the signup flow so verification email dispatch and onboarding proceed.
        } else {
          await Future.delayed(Duration(milliseconds: 300 * attempt));
        }
      }
    }

    return newUser;
  }

  /// Builds a fresh [UserModel] pre-seeded with any completed pre-auth prologue
  /// selections (`WelcomeSetup` + `EggChallenge` + `Hatching`), bundling all
  /// initial state into the single signup/Google provisioning write.
  Future<UserModel> _buildProvisionedNewUser({
    required String uid,
    required String email,
    required String displayName,
    required String? photoUrl,
    required bool isEmailVerified,
  }) async {
    String? appLocale;
    String? translationTargetLang;
    String? ttsVoicePreset;

    try {
      final prefs = await SharedPreferences.getInstance();
      appLocale = prefs.getString('vowl_app_locale');
      translationTargetLang = prefs.getString('translation_target_lang');
      ttsVoicePreset = prefs.getString(TtsVoiceHelper.prefsKeyVoicePreset);
    } catch (_) {}

    final hasPrologue = PreAuthOnboardingCache.hasPendingSyncData;
    final tier = PreAuthOnboardingCache.skillTierCached;
    final starterCoins = hasPrologue
        ? PreAuthOnboardingCache.starterCoinsCached.clamp(0, 250)
        : 0;
    final matchedMascot = hasPrologue
        ? PreAuthOnboardingCache.matchedMascotIdCached
        : null;
    final buddyNick = hasPrologue
        ? PreAuthOnboardingCache.buddyNicknameCached
        : null;
    final buddyNicknames = (buddyNick != null && buddyNick.trim().isNotEmpty)
        ? <String, String>{
            VowlAssets.resolveMascotKey(matchedMascot): buddyNick.trim(),
          }
        : const <String, String>{};
    final coinHistory = starterCoins > 0
        ? CoinLedgerHelper.recordEntry(
            const [],
            titleKey: 'coin_history.egg_hatch_starter_bonus',
            amount: starterCoins,
            isEarned: true,
            params: {if (tier != null) 'tier': tier.id},
          )
        : const <Map<String, dynamic>>[];

    return UserModel(
      id: uid,
      email: email,
      displayName: displayName,
      photoUrl: photoUrl,
      isEmailVerified: isEmailVerified,
      isAdmin: false,
      coins: starterCoins,
      coinHistory: coinHistory,
      lastLoginDate: DateTime.now(),
      currentStreak: 0,
      previousStreak: 0,
      lastStreakDate: null,
      dailyXpHistory: const {},
      recentActivities: const [],
      vowlMascot: matchedMascot,
      buddyNickname: null,
      buddyNicknames: buddyNicknames,
      skillTier: tier?.id,
      placementScore: hasPrologue
          ? PreAuthOnboardingCache.placementScoreCached
          : null,
      appLocale: appLocale,
      translationTargetLang: translationTargetLang,
      ttsVoicePreset: ttsVoicePreset,
      hasCompletedWelcomeSetup:
          PreAuthOnboardingCache.hasCompletedHatchingCached ||
          WelcomeSetupService.isCompletedCached,
    );
  }

  // ---------------------------------------------------------------------------
  // logInWithEmail
  // ---------------------------------------------------------------------------

  @override
  Future<UserModel> logInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw FirebaseAuthException(
        code: 'null-user-after-signin',
        message: 'Firebase returned no user after sign-in.',
      );
    }

    if (PreAuthOnboardingCache.hasPendingSyncData) {
      await PreAuthOnboardingCache.clear();
    }

    // Fetch the full Firestore profile so the caller receives real user data
    // (coins, XP, streak, etc.) immediately — not just the auth credential
    // fields. The real-time stream will keep it current afterwards.
    try {
      final doc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(
          doc.data()!,
          doc.id,
        ).copyWith(isEmailVerified: firebaseUser.emailVerified);
      }
    } catch (e) {
      // If the Firestore fetch fails (e.g., offline), fall through to the
      // minimal model. The persistent stream in AuthRepositoryImpl will
      // deliver the full profile once connectivity is restored.
      di.sl<AppLogger>().warning(
        'AuthRemoteDataSource: Firestore fetch after email login failed: $e',
        tag: 'AuthRemoteDataSource',
      );
    }

    // Fallback: return a minimal model built from auth credentials only.
    return _minimalUserFrom(firebaseUser);
  }

  // ---------------------------------------------------------------------------
  // logInWithGoogle
  // ---------------------------------------------------------------------------

  @override
  Future<bool> logInWithGoogle() async {
    gsignin.GoogleSignInAccount googleUser;
    try {
      // In google_sign_in v7+, initialize() must be called before authenticate().
      // It is safe to call multiple times.
      await _googleSignIn.initialize();
      googleUser = await _googleSignIn.authenticate();
    } catch (e) {
      throw FirebaseAuthException(
        code: 'aborted-by-user',
        message: 'Google sign-in was cancelled or failed: $e',
      );
    }

    final googleAuth = googleUser.authentication;

    // accessToken is not guaranteed on all platforms (notably iOS can return
    // null). idToken alone is sufficient for Firebase credential creation when
    // accessToken is absent.
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user-after-google-signin',
        message: 'Firebase returned no user after Google sign-in.',
      );
    }

    // Refresh the auth ID token before any Firestore read/write so security
    // rules immediately evaluate the newly signed-in Google user cleanly.
    try {
      await user.getIdToken(true);
    } catch (_) {}

    // Query Firestore from the server first (falling back to default cache only
    // if offline) so stale local cache or notification/FCM stub writes never
    // misclassify a brand-new Google user as returning.
    final userDocRef = _firestore.collection('users').doc(user.uid);
    DocumentSnapshot<Map<String, dynamic>> userDoc;
    try {
      userDoc = await userDocRef.get(const GetOptions(source: Source.server));
    } catch (_) {
      userDoc = await userDocRef.get();
    }
    final existingData = userDoc.data();
    final isNewUser = classifyGoogleSignInNewUser(
      additionalUserInfoIsNew: userCredential.additionalUserInfo?.isNewUser,
      docExists: userDoc.exists,
      existingData: existingData,
    );
    final existingPhoto = (existingData?['photoUrl'] as String?)?.trim();
    final existingName = (existingData?['displayName'] as String?)?.trim();

    if (isNewUser) {
      // 1. Authoritative display name for fresh users:
      // Pre-auth Welcome nickname (if chosen) -> Google -> Firebase -> formatted email
      final preAuthNick = PreAuthOnboardingCache.userNicknameCached?.trim();
      final googleName = googleUser.displayName?.trim();
      final firebaseName = user.displayName?.trim();
      String? resolvedName;

      if (preAuthNick != null &&
          preAuthNick.length >= 2 &&
          preAuthNick.toLowerCase() != 'traveler' &&
          preAuthNick.toLowerCase() != 'learner' &&
          preAuthNick.toLowerCase() != 'unknown user' &&
          preAuthNick.toLowerCase() != 'unknown') {
        resolvedName = preAuthNick;
      } else if (googleName != null &&
          googleName.isNotEmpty &&
          googleName.toLowerCase() != 'unknown user' &&
          googleName.toLowerCase() != 'unknown') {
        resolvedName = googleName;
      } else if (firebaseName != null &&
          firebaseName.isNotEmpty &&
          firebaseName.toLowerCase() != 'unknown user' &&
          firebaseName.toLowerCase() != 'unknown') {
        resolvedName = firebaseName;
      } else {
        final emailCandidate = (user.email ?? googleUser.email).trim();
        if (emailCandidate.isNotEmpty && emailCandidate.contains('@')) {
          final prefix = emailCandidate
              .split('@')
              .first
              .replaceAll(RegExp(r'[._\-+0-9]+'), ' ')
              .trim();
          if (prefix.isNotEmpty) {
            resolvedName = prefix
                .split(' ')
                .where((s) => s.isNotEmpty)
                .map(
                  (w) =>
                      w[0].toUpperCase() +
                      (w.length > 1 ? w.substring(1).toLowerCase() : ''),
                )
                .join(' ');
          }
        }
      }
      resolvedName = (resolvedName != null && resolvedName.trim().isNotEmpty)
          ? resolvedName.trim()
          : 'Vowl Learner';

      // 2. Initial photo URL for fresh signup only
      final initialPhotoUrl = googleUser.photoUrl ?? user.photoURL;

      // 3. Immediately update, reload, and refresh token before Firestore write
      try {
        await user.updateDisplayName(resolvedName);
        if (initialPhotoUrl != null && initialPhotoUrl.isNotEmpty) {
          await user.updatePhotoURL(initialPhotoUrl);
        }
        await user.reload();
      } catch (_) {}
      final refreshedUser = _firebaseAuth.currentUser ?? user;
      try {
        await refreshedUser.getIdToken(true);
      } catch (_) {}

      final newUser = await _buildProvisionedNewUser(
        uid: refreshedUser.uid,
        email: refreshedUser.email ?? googleUser.email,
        displayName: resolvedName,
        photoUrl: initialPhotoUrl,
        isEmailVerified: AuthVerificationHelper.isVerifiedUser(refreshedUser),
      );
      final map = newUser.toMap();
      if (map['fcmToken'] == null) {
        map.remove('fcmToken');
      }
      final tzOffsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
      map['lastRewardTimestamp'] = FieldValue.serverTimestamp();
      map['timeZoneOffsetMinutes'] = tzOffsetMinutes;
      map['reminderUtcHour'] = UserGameConstants.computeReminderUtcHour(
        tzOffsetMinutes,
      );
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          await userDocRef.set(map, SetOptions(merge: true));
          if (PreAuthOnboardingCache.hasPendingSyncData) {
            await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
          }
          break;
        } catch (e, stack) {
          if (attempt == 3) {
            di.sl<AppLogger>().error(
              'AuthRemoteDataSource: Firestore provisioning write after Google sign-in failed after 3 attempts: $e',
              error: e,
              stackTrace: stack,
              tag: 'AuthRemoteDataSource',
            );
          } else {
            await Future.delayed(Duration(milliseconds: 300 * attempt));
          }
        }
      }
    } else {
      // RETURNING USER: In-app customizations are authoritative and sacred.
      // Never overwrite an existing account with pre-auth guest prologue data.
      if (PreAuthOnboardingCache.hasPendingSyncData) {
        await PreAuthOnboardingCache.clear();
      }
      // Never overwrite the user's custom avatar or custom display name with Google OAuth defaults.
      final hasCustomName =
          existingName != null &&
          existingName.isNotEmpty &&
          existingName.toLowerCase() != 'unknown user' &&
          existingName.toLowerCase() != 'unknown' &&
          existingName.toLowerCase() != 'vowl learner';

      final googleName = googleUser.displayName?.trim();
      final effectiveName = hasCustomName
          ? existingName
          : ((googleName != null &&
                    googleName.isNotEmpty &&
                    googleName.toLowerCase() != 'unknown user' &&
                    googleName.toLowerCase() != 'unknown')
                ? googleName
                : 'Vowl Learner');

      final hasCustomPhoto = existingPhoto != null && existingPhoto.isNotEmpty;
      final googlePhoto = (googleUser.photoUrl ?? user.photoURL)?.trim();
      final effectivePhoto = hasCustomPhoto
          ? existingPhoto
          : ((googlePhoto != null && googlePhoto.isNotEmpty) ? googlePhoto : null);

      // Keep Firebase Auth in sync with the authoritative Firestore profile
      try {
        if (user.displayName != effectiveName) {
          await user.updateDisplayName(effectiveName);
        }
        if (effectivePhoto != null && user.photoURL != effectivePhoto) {
          await user.updatePhotoURL(effectivePhoto);
        }
        await user.reload();
      } catch (_) {}

      final tzOffsetMinutes = DateTime.now().timeZoneOffset.inMinutes;
      final updates = <String, dynamic>{
        'timeZoneOffsetMinutes': tzOffsetMinutes,
        'reminderUtcHour': UserGameConstants.computeReminderUtcHour(
          tzOffsetMinutes,
        ),
        if (AuthVerificationHelper.isVerifiedUser(user))
          'isEmailVerified': true,
      };
      if (!hasCustomName && effectiveName != 'Vowl Learner') {
        updates['displayName'] = effectiveName;
      }
      if (!hasCustomPhoto && effectivePhoto != null && effectivePhoto.isNotEmpty) {
        updates['photoUrl'] = effectivePhoto;
      }
      if (updates.isNotEmpty) {
        try {
          await userDocRef.set(updates, SetOptions(merge: true));
        } catch (_) {}
      }
    }

    return isNewUser;
  }

  /// Determines whether a Google Sign-In user is brand new (eligible for
  /// pre-auth egg-hatch starter provisioning) vs. an existing returning account.
  ///
  /// Existing accounts NEVER receive pre-auth starter coins even if the user
  /// re-ran the pre-auth flow as a guest beforehand. Conversely, a brand-new
  /// Firebase Auth Google account without genuine progression or prior starter
  /// bonus claim MUST still be classified as new even if a stub document
  /// (e.g. FCM token registration) was created mid-OAuth.
  @visibleForTesting
  static bool classifyGoogleSignInNewUser({
    required bool? additionalUserInfoIsNew,
    required bool docExists,
    required Map<String, dynamic>? existingData,
  }) {
    final data = existingData;
    final coinHistory = data?['coinHistory'];
    final hasClaimedStarter =
        coinHistory is List &&
        coinHistory.any(
          (e) =>
              e is Map && e['titleKey'] == 'coin_history.egg_hatch_starter_bonus',
        );
    final coins = (data?['coins'] as num?)?.toInt() ?? 0;
    final totalExp = (data?['totalExp'] as num?)?.toInt() ?? 0;
    final completedCount = (data?['totalLevelsCompleted'] as num?)?.toInt() ?? 0;
    final hasEmail = (data?['email'] as String?)?.trim().isNotEmpty ?? false;
    final hasSetup = data?['hasCompletedWelcomeSetup'] == true;
    final hasLogin = data?['lastLoginDate'] != null;
    final hasHistory = coinHistory is List && coinHistory.isNotEmpty;

    final hasGenuineActivity =
        totalExp > 0 ||
        coins > 0 ||
        completedCount > 0 ||
        hasSetup ||
        hasClaimedStarter;

    final hasProvisionedProfile =
        docExists &&
        data != null &&
        (hasEmail || hasLogin || hasHistory || hasGenuineActivity);

    if (additionalUserInfoIsNew == true && !hasGenuineActivity) {
      return true;
    }

    return !hasProvisionedProfile;
  }

  // ---------------------------------------------------------------------------
  // logOut
  // ---------------------------------------------------------------------------

  @override
  Future<void> logOut() async {
    // Best-effort: clear the Google provider session. This can fail when the
    // user originally signed in via email/password (no Google session exists)
    // or when the device is offline.
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      di.sl<AppLogger>().warning(
        'AuthRemoteDataSource: Google sign-out failed (non-critical): $e',
        tag: 'AuthRemoteDataSource',
      );
    }

    // Firebase Auth sign-out must always succeed; propagate any exception.
    await _firebaseAuth.signOut();
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Builds a minimal [UserModel] from Firebase Auth credential fields alone
  /// (no Firestore data). Used as a non-destructive fallback when a Firestore
  /// read fails or the profile document isn't available yet — this is never
  /// written back to Firestore, so the real profile is recovered as soon as
  /// a subsequent read succeeds.
  UserModel _minimalUserFrom(User firebaseUser) {
    String? resolvedName = firebaseUser.displayName?.trim();
    String? resolvedPhoto = firebaseUser.photoURL;

    for (final info in firebaseUser.providerData) {
      if (resolvedName == null ||
          resolvedName.isEmpty ||
          resolvedName.toLowerCase() == 'unknown user' ||
          resolvedName.toLowerCase() == 'unknown' ||
          resolvedName.toLowerCase() == 'vowl learner') {
        final infoName = info.displayName?.trim();
        if (infoName != null &&
            infoName.isNotEmpty &&
            infoName.toLowerCase() != 'unknown user' &&
            infoName.toLowerCase() != 'unknown' &&
            infoName.toLowerCase() != 'vowl learner') {
          resolvedName = infoName;
        }
      }
      if (resolvedPhoto == null || resolvedPhoto.isEmpty) {
        final infoPhoto = info.photoURL;
        if (infoPhoto != null && infoPhoto.isNotEmpty) {
          resolvedPhoto = infoPhoto;
        }
      }
    }

    if (resolvedName == null ||
        resolvedName.isEmpty ||
        resolvedName.toLowerCase() == 'unknown user' ||
        resolvedName.toLowerCase() == 'unknown' ||
        resolvedName.toLowerCase() == 'vowl learner') {
      final emailCandidate = (firebaseUser.email ?? '').trim();
      if (emailCandidate.contains('@')) {
        final prefix = emailCandidate
            .split('@')
            .first
            .replaceAll(RegExp(r'[._\-+0-9]+'), ' ')
            .trim();
        if (prefix.isNotEmpty) {
          resolvedName = prefix
              .split(' ')
              .where((s) => s.isNotEmpty)
              .map(
                (w) =>
                    w[0].toUpperCase() +
                    (w.length > 1 ? w.substring(1).toLowerCase() : ''),
              )
              .join(' ');
        }
      }
    }

    return UserModel(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: resolvedName,
      photoUrl: resolvedPhoto,
      isEmailVerified: firebaseUser.emailVerified,
      hasCompletedWelcomeSetup: WelcomeSetupService.isReturningAccountTimestamps(
        creationTime: firebaseUser.metadata.creationTime,
        lastSignInTime: firebaseUser.metadata.lastSignInTime,
      ),
      lastDailyRewardDate:
          DateTime.now(), // Defensively prevents false startup daily reward triggers
      dailyXpHistory: const {},
      recentActivities: const [],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'dart:async';

import 'package:vowl/core/utils/auth_verification_helper.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

// Modular Feature Routes
import 'package:vowl/features/auth/auth_routes.dart';
import 'package:vowl/features/games/game_routes.dart';
import 'package:vowl/features/home/home_routes.dart';
import 'package:vowl/features/daily_words/daily_words_routes.dart';
import 'package:vowl/features/translation/translation_routes.dart';

/// Central declarative application router configuring all modular feature routes,
/// navigation redirects (auth gates, age gates), deep-linking, and analytics observers.
class AppRouter {
  AppRouter._(); // Non-instantiable.

  /// Global navigator key for the root Navigator, allowing full-screen modal overlays
  /// and dialogs to be pushed above the bottom navigation shell.
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'rootNavigator');

  // ── Route path constants ──────────────────────────────────────────────────

  /// Pending deep-link destination URL to route to once initialization finishes.
  static String? pendingDeepLink;

  static const String initialRoute = '/splash';
  static const String splashRoute = '/splash';
  static const String onboardingRoute = AuthRoutes.onboardingRoute;
  static const String homeRoute = '/home';
  static const String gamesRoute = '/games';
  static const String allGamesRoute = '/all-games';
  static const String loginRoute = '/login';
  static const String signupRoute = '/signup';
  static const String premiumRoute = '/premium';
  static const String profileRoute = '/profile';
  static const String progressDashboardRoute = '/progress-dashboard';
  static const String settingsRoute = '/settings';
  static const String leaderboardRoute = '/leaderboard';
  static const String ranksRoute = '/ranks';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String trophyRoomRoute = '/trophy-room';
  static const String verifyEmailRoute = '/verify-email';
  static const String levelsRoute = '/levels';
  static const String categoryGamesRoute = '/category-games';
  static const String libraryRoute = '/library';
  static const String streakRoute = '/streak';
  static const String levelRoute = '/level-details';
  static const String adventureXPRoute = '/xp-details';
  static const String questCoinsRoute = '/coins-details';
  static const String questSequenceRoute = '/quest-sequence';
  static const String referralRoute = '/referral';
  static const String arenaRoute = '/arena';
  static const String arenaHistoryRoute = '/arena-history';
  static const String masteryDuelRoute = '/mastery-duel';
  static const String duelRoute = '/duel/:roomCode';
  static const String inviteRoute = '/invite/:code';

  // Daily Words
  static const String dailyWordsRoute = DailyWordsRoutes.dailyWordsRoute;
  static const String wordBankRoute = DailyWordsRoutes.wordBankRoute;

  // Translation
  static const String translateRoute = '/translate';

  static const String welcomeSetupRoute = '/welcome-setup';
  static const String eggChallengeRoute = '/egg-challenge';
  static const String hatchingRoute = '/hatching';
  static const String saveProgressRoute = HomeRoutes.saveProgressRoute;
  static const String vowlMascotRoute = '/vowl-mascot';

  // ── Router instance ───────────────────────────────────────────────────────

  /// Root tab routes hosted inside the [MainWrapper] bottom navigation shell.
  static const Set<String> rootShellRoutes = {
    homeRoute,
    gamesRoute,
    ranksRoute,
    profileRoute,
  };

  /// Splash, auth, and onboarding gate routes that must resolve before
  /// entering the main application shell.
  static const Set<String> preHomeGateRoutes = {
    splashRoute,
    onboardingRoute,
    loginRoute,
    signupRoute,
    forgotPasswordRoute,
    verifyEmailRoute,
    welcomeSetupRoute,
    eggChallengeRoute,
    hatchingRoute,
    saveProgressRoute,
  };

  /// Returns `true` if [pathOrUri] targets a root bottom-navigation shell tab.
  static bool isRootShellRoute(String pathOrUri) {
    final path = Uri.tryParse(pathOrUri)?.path ?? pathOrUri;
    return rootShellRoutes.contains(path);
  }

  /// Returns `true` if [pathOrUri] targets a splash, auth, or onboarding gate.
  static bool isPreHomeGateRoute(String pathOrUri) {
    final path = Uri.tryParse(pathOrUri)?.path ?? pathOrUri;
    return preHomeGateRoutes.contains(path);
  }

  static bool _isConsumingPendingDeepLink = false;

  /// The global [GoRouter] instance configured with observers, redirects, and routes.
  static final GoRouter router = _createRouter();

  static GoRouter _createRouter() {
    final instance = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: initialRoute,
      observers: [
        // Guard: FirebaseAnalyticsObserver is only attached when Firebase is
        // initialised, preventing crashes in unit tests that don't boot Firebase.
        if (Firebase.apps.isNotEmpty)
          FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
      ],
      // Refreshes the router whenever the AuthBloc stream emits a new state,
      // triggering the redirect logic below.
      refreshListenable: _StreamListenable(di.sl<AuthBloc>().stream),
      redirect: _redirect,
      routes: [
        ...AuthRoutes.routes,
        ...GameRoutes.routes,
        ...HomeRoutes.routes,
        ...DailyWordsRoutes.routes,
        ...translationRoutes,
      ],
      // FIX (HIGH-6): Replace bare Text with an actionable error page that
      // gives the user a path back to safety instead of a dead-end screen.
      errorBuilder: (context, state) => _RouterErrorPage(path: state.uri.path),
    );
    attachDeepLinkListener(instance);
    return instance;
  }

  /// Attaches the listener that pushes queued sub-route deep links onto `/home`
  /// once the router settles on `/home`, guaranteeing a synthetic back stack.
  @visibleForTesting
  static void attachDeepLinkListener(GoRouter targetRouter) {
    targetRouter.routerDelegate.addListener(
      () => _onRouterChanged(targetRouter),
    );
  }

  static void _onRouterChanged(GoRouter targetRouter) {
    if (pendingDeepLink == null || _isConsumingPendingDeepLink) return;
    final config = targetRouter.routerDelegate.currentConfiguration;
    if (config.isEmpty) return;
    if (config.uri.path == homeRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        consumePendingDeepLinkIfAtHome(targetRouter: targetRouter);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  /// Consumes [pendingDeepLink] when [targetRouter] (defaults to [router]) is
  /// currently at `/home`, pushing sub-routes on top of `/home` so system and
  /// in-app back navigation returns to Home instead of exiting the app.
  static void consumePendingDeepLinkIfAtHome({
    @visibleForTesting GoRouter? targetRouter,
  }) {
    final activeRouter = targetRouter ?? router;
    final rawLink = pendingDeepLink;
    if (rawLink == null || _isConsumingPendingDeepLink) return;
    final link = rawLink == '/' ? homeRoute : rawLink;

    final config = activeRouter.routerDelegate.currentConfiguration;
    if (config.isEmpty || config.uri.path != homeRoute) return;

    if (isRootShellRoute(link) || isPreHomeGateRoute(link)) {
      pendingDeepLink = null;
      if (link != homeRoute) {
        activeRouter.go(link);
      }
      return;
    }

    _isConsumingPendingDeepLink = true;
    pendingDeepLink = null;
    try {
      // Clear any pageless modals/sheets sitting over /home before pushing.
      final rootNav = activeRouter.routerDelegate.navigatorKey.currentState;
      if (rootNav != null && rootNav.canPop()) {
        rootNav.popUntil((route) => route.isFirst);
      }
      activeRouter.push(link);
    } finally {
      _isConsumingPendingDeepLink = false;
    }
  }

  /// Navigates to a notification or deep-link [path] while preserving a
  /// production-standard back stack anchored at `/home`:
  /// - If still in splash/auth/onboarding/setup, queues [pendingDeepLink].
  /// - If [path] is a root shell tab, navigates directly with `go`.
  /// - If [path] is a sub-screen (e.g. `/streak`, `/daily-words`,
  ///   `/leaderboard`), ensures `/home` is the base route and pushes [path]
  ///   on top so pressing Back returns to Home instead of closing the app.
  static void navigateFromNotification(
    String path, {
    @visibleForTesting GoRouter? targetRouter,
  }) {
    final normalizedPath = path == '/' ? homeRoute : path;
    final activeRouter = targetRouter ?? router;
    final config = activeRouter.routerDelegate.currentConfiguration;
    final currentPath = config.isEmpty ? '' : config.uri.path;
    final currentFullUri = config.isEmpty ? '' : config.uri.toString();

    if (currentPath.isEmpty || isPreHomeGateRoute(currentPath)) {
      pendingDeepLink = normalizedPath;
      return;
    }

    if (isRootShellRoute(normalizedPath)) {
      pendingDeepLink = null;
      activeRouter.go(normalizedPath);
      return;
    }

    final targetPath = Uri.tryParse(normalizedPath)?.path ?? normalizedPath;
    final rootNav = activeRouter.routerDelegate.navigatorKey.currentState;

    // Already on the destination with a real route underneath: keep stack clean.
    if ((currentFullUri == normalizedPath || currentPath == targetPath) &&
        activeRouter.canPop()) {
      return;
    }

    // Already on /home: clear any open dialog/sheet and push directly.
    if (currentPath == homeRoute) {
      pendingDeepLink = null;
      if (rootNav != null && rootNav.canPop()) {
        rootNav.popUntil((route) => route.isFirst);
      }
      activeRouter.push(normalizedPath);
      return;
    }

    // On another tab (/games, /ranks, /profile) or another pushed flow:
    // reset to /home first, then the router listener pushes `normalizedPath` on top.
    pendingDeepLink = normalizedPath;
    activeRouter.go(homeRoute);
  }

  // ── Deep-link normalization ───────────────────────────────────────────────

  /// Normalizes incoming deep links across custom schemes (e.g. `vowl://invite/CODE`,
  /// `vowl://vowl.in/invite/CODE`, `vowl:///invite/CODE`) and HTTPS App Links
  /// (`https://vowl.in/invite/CODE`) into canonical internal route paths.
  static String? normalizeDeepLink(Uri uri) {
    if (uri.scheme == 'vowl') {
      final host = uri.host.toLowerCase();
      // Handle custom scheme format where path segments are parsed as host:
      // e.g. vowl://invite/CODE or vowl://invite?code=CODE
      if (host == 'invite') {
        final queryCode = uri.queryParameters['code']?.trim();
        final pathCode = uri.path.replaceAll('/', '').trim();
        final code = (queryCode != null && queryCode.isNotEmpty)
            ? queryCode
            : pathCode;
        return code.isNotEmpty ? '/invite/$code' : referralRoute;
      }
      // e.g. vowl://duel/ROOM123 or vowl://duel?code=ROOM123
      if (host == 'duel' || host == 'arena') {
        final queryCode = uri.queryParameters['roomCode']?.trim() ??
            uri.queryParameters['code']?.trim();
        final pathCode = uri.path.replaceAll('/', '').trim();
        final room = (queryCode != null && queryCode.isNotEmpty)
            ? queryCode
            : pathCode;
        return room.isNotEmpty ? '/duel/$room' : arenaRoute;
      }
      // e.g. vowl://verify-email
      if (host == 'verify-email') {
        return verifyEmailRoute;
      }
      // e.g. vowl://login
      if (host == 'login') {
        return loginRoute;
      }
      // e.g. vowl://referral
      if (host == 'referral') {
        return referralRoute;
      }
      // Standard authority format: vowl://vowl.in/invite?code=CODE
      if (uri.path == '/invite' && uri.queryParameters.containsKey('code')) {
        final code = uri.queryParameters['code']!.trim();
        if (code.isNotEmpty) return '/invite/$code';
      }
      // Standard authority format: vowl://vowl.in/duel?code=ROOM
      if (uri.path == '/duel' &&
          (uri.queryParameters.containsKey('code') ||
              uri.queryParameters.containsKey('roomCode'))) {
        final room = (uri.queryParameters['roomCode'] ??
                uri.queryParameters['code'])!
            .trim();
        if (room.isNotEmpty) return '/duel/$room';
      }
      // Standard authority format: vowl://vowl.in/invite/CODE or vowl:///invite/CODE
      if (uri.path.isNotEmpty && uri.path != '/') {
        return uri.path;
      }
    } else if (uri.scheme == 'https' || uri.scheme == 'http') {
      // e.g. https://vowl.in/invite?code=CODE
      if (uri.path == '/invite' && uri.queryParameters.containsKey('code')) {
        final code = uri.queryParameters['code']!.trim();
        if (code.isNotEmpty) return '/invite/$code';
      }
      // e.g. https://vowl.in/duel?code=ROOM
      if (uri.path == '/duel' &&
          (uri.queryParameters.containsKey('code') ||
              uri.queryParameters.containsKey('roomCode'))) {
        final room = (uri.queryParameters['roomCode'] ??
                uri.queryParameters['code'])!
            .trim();
        if (room.isNotEmpty) return '/duel/$room';
      }
      if (uri.path.isNotEmpty && uri.path != '/') {
        return uri.path;
      }
    }
    return null;
  }

  // ── Redirect logic ────────────────────────────────────────────────────────

  static String? _redirect(BuildContext context, GoRouterState state) {
    final config = router.routerDelegate.currentConfiguration;
    final normalized = normalizeDeepLink(state.uri);
    if (normalized != null &&
        !isRootShellRoute(normalized) &&
        !isPreHomeGateRoute(normalized)) {
      pendingDeepLink ??= normalized;
      // When already settled on /home, redirecting back to /home is a no-op in
      // RouterDelegate.setNewRoutePath and won't trigger notifyListeners, so
      // schedule post-frame consumption explicitly.
      if (config.isNotEmpty && config.uri.path == homeRoute) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          consumePendingDeepLinkIfAtHome(targetRouter: router);
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    }
    return resolveRedirectForState(
      uri: state.uri,
      authState: di.sl<AuthBloc>().state,
      firebaseUser: di.sl.isRegistered<FirebaseAuth>()
          ? di.sl<FirebaseAuth>().currentUser
          : null,
    );
  }

  /// Resolves the immediate destination after a brand-new OAuth sign-in
  /// (Google) succeeds, routing straight to [homeRoute] if the user already
  /// finished pre-auth hatching before signing in (even after provisioning
  /// synced and cleared [PreAuthOnboardingCache]).
  static String resolvePostOAuthNewUserRoute({required String userName}) {
    if (PreAuthOnboardingCache.hasCompletedOrSyncedHatching) {
      return homeRoute;
    }
    final encoded = Uri.encodeComponent(userName);
    if (!WelcomeSetupService.isCompletedCached) {
      return '$welcomeSetupRoute?name=$encoded';
    }
    if (!PreAuthOnboardingCache.hasCompletedEggChallengeCached) {
      return '$eggChallengeRoute?name=$encoded';
    }
    return '$hatchingRoute?name=$encoded';
  }

  /// Evaluates navigation redirects deterministically for the current [uri],
  /// [authState], and optional [firebaseUser].
  @visibleForTesting
  static String? resolveRedirectForState({
    required Uri uri,
    required AuthState authState,
    User? firebaseUser,
  }) {
    // 0. Normalize incoming deep link if present
    final normalized = normalizeDeepLink(uri);
    final path = normalized ?? uri.path;

    final isAuthenticated = authState.status == AuthStatus.authenticated;
    final isVerified =
        (authState.user?.isEmailVerified ?? false) ||
        AuthVerificationHelper.isVerifiedUser(firebaseUser);

    final isOnboardingRoute = path == onboardingRoute;
    final isLoginRoute = path == loginRoute;
    final isSignupRoute = path == signupRoute;
    final isForgotPasswordRoute = path == forgotPasswordRoute;
    final isSplashRoute = path == splashRoute;

    final isAuthRoute = isLoginRoute || isSignupRoute || isForgotPasswordRoute;
    final isPrologueRoute =
        path == welcomeSetupRoute ||
        path == eggChallengeRoute ||
        path == hatchingRoute ||
        path == saveProgressRoute;
    final isAllowedUnauth =
        isAuthRoute || isSplashRoute || isOnboardingRoute || isPrologueRoute;

    // Splash: always allowed while auth resolves.
    if (isSplashRoute) return null;

    // 1. Auth state still unknown — send back to splash.
    if (authState.status == AuthStatus.unknown) return splashRoute;

    // 2. Logout in progress — do not redirect mid-transition and drop any
    // queued deep link so it cannot carry over into a different account.
    if (authState.status == AuthStatus.loggingOut) {
      pendingDeepLink = null;
      return null;
    }

    // 3. Unauthenticated — capture duel/invite deep links before forcing onboarding/prologue.
    if (!isAuthenticated) {
      if (path.startsWith('/duel/') || path.startsWith('/invite/')) {
        AppRouter.pendingDeepLink = path;
      }
      if (!OnboardingService.isCompletedCached) {
        return isOnboardingRoute ? null : onboardingRoute;
      }
      if (!isAllowedUnauth) {
        if (PreAuthOnboardingCache.hasCompletedOrSyncedHatching) {
          return saveProgressRoute;
        }
        // Signed-out and deleted-account sessions land cleanly on /login
        // instead of replaying pre-auth WelcomeSetup / EggChallenge.
        if (OnboardingService.hasCompletedAuthSessionCached) {
          return loginRoute;
        }
        if (!WelcomeSetupService.isCompletedCached) {
          return welcomeSetupRoute;
        }
        if (!PreAuthOnboardingCache.hasCompletedEggChallengeCached) {
          return eggChallengeRoute;
        }
        if (!PreAuthOnboardingCache.hasCompletedHatchingCached) {
          return hatchingRoute;
        }
        return signupRoute;
      }
      return null;
    }

    // 4. Authenticated but email not verified.
    if (!isVerified) {
      if (path != verifyEmailRoute) return verifyEmailRoute;
      return null;
    }

    final user = authState.user;
    final authName = user?.displayName;
    final resolvedName = (authName != null && authName.trim().isNotEmpty)
        ? authName
        : (firebaseUser?.displayName ?? 'Traveler');
    final encodedName = Uri.encodeComponent(resolvedName);

    final isRecentAuth = WelcomeSetupService.isRecentAccountTimestamps(
      creationTime: firebaseUser?.metadata.creationTime,
      lastSignInTime: firebaseUser?.metadata.lastSignInTime,
    );
    final isReturningAccount =
        (user != null &&
            (user.totalLevelsCompleted > 0 || user.totalExp > 0)) ||
        WelcomeSetupService.isReturningAccountTimestamps(
          creationTime: firebaseUser?.metadata.creationTime,
          lastSignInTime: firebaseUser?.metadata.lastSignInTime,
        );
    final hasCompletedRemoteSetup = user?.hasCompletedWelcomeSetup ?? false;
    final needsWelcomeSetup =
        !WelcomeSetupService.isCompletedCached && !hasCompletedRemoteSetup;

    // 5. Resume pending welcome setup until Start Learning is tapped,
    // even if the app was closed midway and cold-started through Splash.
    if (WelcomeSetupService.isPendingCached &&
        needsWelcomeSetup &&
        !PreAuthOnboardingCache.hasCompletedOrSyncedHatching) {
      if (path == welcomeSetupRoute) return null;
      final returningSuffix = isReturningAccount ? '&returning=1' : '';
      return '$welcomeSetupRoute?name=$encodedName$returningSuffix';
    }

    // Process pending deep link if app cold-started from notification or unauth state
    if (AppRouter.pendingDeepLink != null) {
      final link = AppRouter.pendingDeepLink == '/'
          ? homeRoute
          : AppRouter.pendingDeepLink!;
      if (isRootShellRoute(link) || isPreHomeGateRoute(link)) {
        AppRouter.pendingDeepLink = null;
        return path == link ? null : link;
      }
      // Sub-route (e.g. /streak, /daily-words, /leaderboard, /duel/..., /invite/...):
      // Land on /home first so the back stack is [/home, link] and pressing
      // Back returns to Home instead of closing the app.
      if (path != homeRoute) {
        return homeRoute;
      }
      // Arriving at /home now; keep pendingDeepLink for post-navigation push.
      return null;
    }

    // Redirect to canonical path if an external deep link arrived with non-canonical URI
    if (normalized != null && normalized != uri.path) {
      return normalized;
    }

    // 6. Authenticated and verified — redirect away from auth/verify/root,
    // and prevent replaying prologue routes once hatching has already happened.
    // Note: Keep authenticated users who signed in BEFORE hatching (e.g.
    // /login -> Google Sign-In -> /welcome-setup -> /egg-challenge) allowed
    // onto prologue routes until they have a synced/hatched mascot or progress.
    final hasAlreadyHatched =
        PreAuthOnboardingCache.hasCompletedOrSyncedHatching ||
        (user != null &&
            (user.vowlMascot != null ||
                user.totalLevelsCompleted > 0 ||
                user.totalExp > 0));
    if (isPrologueRoute && hasAlreadyHatched) {
      return homeRoute;
    }

    final isAlreadyProvisioned =
        PreAuthOnboardingCache.hasCompletedOrSyncedHatching ||
        hasCompletedRemoteSetup;
    if (isAlreadyProvisioned &&
        (isAuthRoute || path == verifyEmailRoute || path == '/')) {
      return homeRoute;
    }

    if (isAuthRoute || path == verifyEmailRoute || path == '/') {
      final isNewUser = isRecentAuth && !isReturningAccount;

      if (isNewUser) {
        if (needsWelcomeSetup) {
          return '$welcomeSetupRoute?name=$encodedName';
        }
        if (!PreAuthOnboardingCache.hasCompletedEggChallengeCached) {
          return '$eggChallengeRoute?name=$encodedName';
        }
        return '$hatchingRoute?name=$encodedName';
      }
      // Returning user created before WelcomeSetup existed: show setup once so
      // preferences sync to Firestore, then send straight to /home (never hatching).
      if (needsWelcomeSetup && user != null) {
        return '$welcomeSetupRoute?name=$encodedName&returning=1';
      }
      return homeRoute;
    }

    return null;
  }
}

// ---------------------------------------------------------------------------
// Private: stream-based ChangeNotifier for GoRouter.refreshListenable
// ---------------------------------------------------------------------------

class _StreamListenable extends ChangeNotifier {
  final Stream stream;
  late final StreamSubscription _subscription;

  _StreamListenable(this.stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Private: Proper error page
// FIX (HIGH-6): Previously the errorBuilder returned Scaffold(body: Center(
// child: Text(...))) with no recovery action. Users who landed on an unknown
// route were completely stuck. This page provides the path, an explanation,
// and a "Go Home" button.
// ---------------------------------------------------------------------------

class _RouterErrorPage extends StatelessWidget {
  final String path;
  const _RouterErrorPage({required this.path});

  @override
  Widget build(BuildContext context) {
    final localeService = di.sl<LocaleService>();
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VowlBentoCard(
                          borderRadius: 18,
                          backgroundColor: tokens.surfaceVariant,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: tokens.error.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.explore_off_rounded,
                                  size: 28,
                                  color: tokens.error,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                localeService.tr(
                                  'router.error.no_route_defined',
                                  fallback: 'Page Not Found',
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: textTheme.headlineSmall?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                path,
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        VowlBentoButton(
                          label: localeService.tr(
                            'router.error.go_home',
                            fallback: 'Go Home',
                          ),
                          leadingIcon: Icons.home_rounded,
                          borderRadius: 14,
                          minHeight: 52,
                          onTap: () => context.go(AppRouter.homeRoute),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

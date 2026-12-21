import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

class _MockFirebaseUser extends Mock implements firebase_auth.User {}

class _MockUserMetadata extends Mock implements firebase_auth.UserMetadata {}

class _MockUserInfo extends Mock implements firebase_auth.UserInfo {}

void main() {
  group('AppRouter.normalizeDeepLink', () {
    test('normalizes custom scheme vowl://invite/CODE', () {
      final uri = Uri.parse('vowl://invite/VOWL-VIP-100');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/VOWL-VIP-100');
    });

    test('normalizes custom scheme vowl://invite?code=CODE', () {
      final uri = Uri.parse('vowl://invite?code=SUMMER2026');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/SUMMER2026');
    });

    test('normalizes custom scheme with authority vowl://vowl.in/invite/CODE', () {
      final uri = Uri.parse('vowl://vowl.in/invite/GOLDENPASS');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/GOLDENPASS');
    });

    test('normalizes custom scheme with query vowl://vowl.in/invite?code=CODE', () {
      final uri = Uri.parse('vowl://vowl.in/invite?code=BONUS50');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/BONUS50');
    });

    test('normalizes 3-slash custom scheme vowl:///invite/CODE', () {
      final uri = Uri.parse('vowl:///invite/SLASHCODE');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/SLASHCODE');
    });

    test('normalizes HTTPS invite URL https://vowl.in/invite/CODE', () {
      final uri = Uri.parse('https://vowl.in/invite/HTTPSCODE');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/HTTPSCODE');
    });

    test('normalizes HTTPS invite with query param https://vowl.in/invite?code=CODE', () {
      final uri = Uri.parse('https://vowl.in/invite?code=QUERYPASS');
      expect(AppRouter.normalizeDeepLink(uri), '/invite/QUERYPASS');
    });

    test('normalizes custom scheme duel vowl://duel/ROOM777', () {
      final uri = Uri.parse('vowl://duel/ROOM777');
      expect(AppRouter.normalizeDeepLink(uri), '/duel/ROOM777');
    });

    test('normalizes custom scheme duel with query param vowl://duel?roomCode=ROOM888', () {
      final uri = Uri.parse('vowl://duel?roomCode=ROOM888');
      expect(AppRouter.normalizeDeepLink(uri), '/duel/ROOM888');
    });

    test('normalizes custom scheme duel with authority vowl://vowl.in/duel/ROOM999', () {
      final uri = Uri.parse('vowl://vowl.in/duel/ROOM999');
      expect(AppRouter.normalizeDeepLink(uri), '/duel/ROOM999');
    });

    test('normalizes HTTPS duel URL https://vowl.in/duel/ROOM123', () {
      final uri = Uri.parse('https://vowl.in/duel/ROOM123');
      expect(AppRouter.normalizeDeepLink(uri), '/duel/ROOM123');
    });

    test('normalizes custom scheme verify-email vowl://verify-email and vowl://vowl.in/verify-email', () {
      expect(AppRouter.normalizeDeepLink(Uri.parse('vowl://verify-email')), '/verify-email');
      expect(AppRouter.normalizeDeepLink(Uri.parse('vowl://vowl.in/verify-email')), '/verify-email');
    });

    test('normalizes custom scheme login vowl://login and vowl://vowl.in/login', () {
      expect(AppRouter.normalizeDeepLink(Uri.parse('vowl://login')), '/login');
      expect(AppRouter.normalizeDeepLink(Uri.parse('vowl://vowl.in/login')), '/login');
    });

    test('normalizes custom scheme referral hub vowl://referral', () {
      expect(AppRouter.normalizeDeepLink(Uri.parse('vowl://referral')), '/referral');
    });

    test('returns null for non-deep-link paths (internal navigation)', () {
      expect(AppRouter.normalizeDeepLink(Uri.parse('/home')), isNull);
      expect(AppRouter.normalizeDeepLink(Uri.parse('/profile')), isNull);
    });
  });

  group('AppRouter.resolveRedirectForState (welcome setup persistence)', () {
    final verifiedUser = AuthState.authenticated(
      const UserEntity(
        id: 'u1',
        email: 'aria@vowl.app',
        displayName: 'Aria',
        isEmailVerified: true,
      ),
    );

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await WelcomeSetupService.resetSetup();
    });

    tearDown(() async {
      await WelcomeSetupService.resetSetup();
    });

    test(
      'returns user from /home back to welcomeSetupRoute while setup is pending',
      () async {
        await WelcomeSetupService.markPending();

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: verifiedUser,
          ),
          '/welcome-setup?name=Aria',
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/welcome-setup'),
            authState: verifiedUser,
          ),
          isNull,
        );
      },
    );

    test(
      'allows /home once completeSetup finishes and for existing users with no pending flag',
      () async {
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: verifiedUser,
          ),
          isNull,
        );

        await WelcomeSetupService.markPending();
        await WelcomeSetupService.completeSetup();

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: verifiedUser,
          ),
          isNull,
        );
      },
    );
  });

  group('AppRouter.resolveRedirectForState (OAuth vs Email verification)', () {
    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await WelcomeSetupService.resetSetup();
    });

    tearDown(() async {
      await WelcomeSetupService.resetSetup();
    });

    test(
      'routes new Google Sign-In user straight to welcomeSetup even if cached entity lags isEmailVerified',
      () {
        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final googleInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime).thenReturn(now);
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => fbUser.emailVerified).thenReturn(true);
        when(() => fbUser.providerData).thenReturn([googleInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);
        when(() => fbUser.displayName).thenReturn('Aria');

        final laggingAuthState = AuthState.authenticated(
          const UserEntity(
            id: 'g1',
            email: 'aria@gmail.com',
            displayName: 'Aria',
            isEmailVerified: false,
          ),
        );

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/signup'),
            authState: laggingAuthState,
            firebaseUser: fbUser,
          ),
          '/welcome-setup?name=Aria',
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/login'),
            authState: laggingAuthState,
            firebaseUser: fbUser,
          ),
          '/welcome-setup?name=Aria',
        );
      },
    );

    test(
      'routes unverified email/password signup user to /verify-email',
      () {
        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final passwordInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime).thenReturn(now);
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => passwordInfo.providerId).thenReturn('password');
        when(() => fbUser.emailVerified).thenReturn(false);
        when(() => fbUser.providerData).thenReturn([passwordInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);

        final unverifiedEmailState = AuthState.authenticated(
          const UserEntity(
            id: 'e1',
            email: 'aria@vowl.app',
            displayName: 'Aria',
            isEmailVerified: false,
          ),
        );

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/signup'),
            authState: unverifiedEmailState,
            firebaseUser: fbUser,
          ),
          '/verify-email',
        );
      },
    );

    test(
      'routes reinstalled returning user with hasCompletedWelcomeSetup straight to /home without setup or hatching',
      () {
        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final googleInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime)
            .thenReturn(now.subtract(const Duration(days: 30)));
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => fbUser.emailVerified).thenReturn(true);
        when(() => fbUser.providerData).thenReturn([googleInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);
        when(() => fbUser.displayName).thenReturn('Aria');

        final returningAuthState = AuthState.authenticated(
          const UserEntity(
            id: 'r1',
            email: 'aria@gmail.com',
            displayName: 'Aria',
            isEmailVerified: true,
            hasCompletedWelcomeSetup: true,
            appLocale: 'hi',
            translationTargetLang: 'es',
            ttsVoicePreset: 'indian_english',
          ),
        );

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/login'),
            authState: returningAuthState,
            firebaseUser: fbUser,
          ),
          '/home',
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/'),
            authState: returningAuthState,
            firebaseUser: fbUser,
          ),
          '/home',
        );
      },
    );

    test(
      'routes legacy returning user without hasCompletedWelcomeSetup once to welcomeSetup with returning=1',
      () async {
        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final googleInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime)
            .thenReturn(now.subtract(const Duration(days: 60)));
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => fbUser.emailVerified).thenReturn(true);
        when(() => fbUser.providerData).thenReturn([googleInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);
        when(() => fbUser.displayName).thenReturn('Aria');

        final legacyUserState = AuthState.authenticated(
          const UserEntity(
            id: 'legacy-1',
            email: 'aria@gmail.com',
            displayName: 'Aria',
            isEmailVerified: true,
            hasCompletedWelcomeSetup: false,
            totalExp: 240,
            completedLevels: {
              'word_formation': [1, 2],
            },
          ),
        );

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/login'),
            authState: legacyUserState,
            firebaseUser: fbUser,
          ),
          '/welcome-setup?name=Aria&returning=1',
        );

        await WelcomeSetupService.markPending();
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: legacyUserState,
            firebaseUser: fbUser,
          ),
          '/welcome-setup?name=Aria&returning=1',
        );
      },
    );
  });

  group('AppRouter.resolveRedirectForState (pendingDeepLink back stack)', () {
    final verifiedUser = AuthState.authenticated(
      const UserEntity(
        id: 'u-notif',
        email: 'notif@vowl.app',
        displayName: 'Aria',
        isEmailVerified: true,
        hasCompletedWelcomeSetup: true,
      ),
    );

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await WelcomeSetupService.completeSetup();
      AppRouter.pendingDeepLink = null;
    });

    tearDown(() async {
      AppRouter.pendingDeepLink = null;
      await WelcomeSetupService.resetSetup();
    });

    test(
      'preserves sub-route pendingDeepLink through auth/home so /home sits underneath',
      () {
        AppRouter.pendingDeepLink = AppRouter.streakRoute;

        // Coming from login/root redirects to /home first, keeping pendingDeepLink.
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/login'),
            authState: verifiedUser,
          ),
          AppRouter.homeRoute,
        );
        expect(AppRouter.pendingDeepLink, AppRouter.streakRoute);

        // Arriving at /home allows /home to mount before pushing /streak.
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.homeRoute),
            authState: verifiedUser,
          ),
          isNull,
        );
        expect(AppRouter.pendingDeepLink, AppRouter.streakRoute);
      },
    );

    test(
      'consumes root shell tab pendingDeepLink directly via redirect',
      () {
        AppRouter.pendingDeepLink = AppRouter.ranksRoute;

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.homeRoute),
            authState: verifiedUser,
          ),
          AppRouter.ranksRoute,
        );
        expect(AppRouter.pendingDeepLink, isNull);
      },
    );

    test(
      'keeps sub-route pendingDeepLink intact when user is unauthenticated',
      () {
        AppRouter.pendingDeepLink = AppRouter.dailyWordsRoute;

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.homeRoute),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.onboardingRoute,
        );
        expect(AppRouter.pendingDeepLink, AppRouter.dailyWordsRoute);
      },
    );
  });

  group('AppRouter notification synthetic back stack (widget)', () {
    GoRouter buildTestRouter({String initialLocation = AppRouter.homeRoute}) {
      late final GoRouter router;
      router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: AppRouter.splashRoute,
            builder: (context, state) => const Scaffold(body: Text('Splash')),
          ),
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => Scaffold(
              body: shell,
              bottomNavigationBar: const SizedBox(height: 40),
            ),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.homeRoute,
                    builder: (context, state) =>
                        const Scaffold(body: Text('Home Tab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.gamesRoute,
                    builder: (context, state) =>
                        const Scaffold(body: Text('Games Tab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.ranksRoute,
                    builder: (context, state) =>
                        const Scaffold(body: Text('Ranks Tab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRouter.profileRoute,
                    builder: (context, state) =>
                        const Scaffold(body: Text('Profile Tab')),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: AppRouter.streakRoute,
            builder: (context, state) =>
                const Scaffold(body: Text('Streak Screen')),
          ),
          GoRoute(
            path: AppRouter.dailyWordsRoute,
            builder: (context, state) =>
                const Scaffold(body: Text('Daily Words Screen')),
          ),
          GoRoute(
            path: AppRouter.leaderboardRoute,
            builder: (context, state) =>
                const Scaffold(body: Text('Leaderboard Screen')),
          ),
          GoRoute(
            path: AppRouter.settingsRoute,
            builder: (context, state) =>
                const Scaffold(body: Text('Settings Screen')),
          ),
        ],
      );
      AppRouter.attachDeepLinkListener(router);
      return router;
    }

    setUp(() {
      AppRouter.pendingDeepLink = null;
    });

    tearDown(() {
      AppRouter.pendingDeepLink = null;
    });

    testWidgets(
      'cold-start notification pushes /streak onto /home so system back returns to /home',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.splashRoute);
        AppRouter.pendingDeepLink = AppRouter.streakRoute;

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        // Simulate splash completing navigation to /home.
        router.go(AppRouter.homeRoute);
        await tester.pumpAndSettle();

        expect(find.text('Streak Screen'), findsOneWidget);
        expect(router.canPop(), isTrue);

        // System back button returns to /home instead of exiting the app.
        final handled = await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(handled, isTrue);
        expect(find.text('Home Tab'), findsOneWidget);
        expect(router.canPop(), isFalse);
      },
    );

    testWidgets(
      'warm notification tap from /games tab resets to /home and pushes /streak',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.gamesRoute);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.text('Games Tab'), findsOneWidget);

        AppRouter.navigateFromNotification(
          AppRouter.streakRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();

        expect(find.text('Streak Screen'), findsOneWidget);
        expect(router.canPop(), isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Home Tab'), findsOneWidget);
      },
    );

    testWidgets(
      'warm notification tap from /settings clears /settings and opens /daily-words over /home',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.homeRoute);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        router.push(AppRouter.settingsRoute);
        await tester.pumpAndSettle();
        expect(find.text('Settings Screen'), findsOneWidget);

        AppRouter.navigateFromNotification(
          AppRouter.dailyWordsRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();

        expect(find.text('Daily Words Screen'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Home Tab'), findsOneWidget);
      },
    );

    testWidgets(
      'warm notification tap while on /home pushes /leaderboard directly and back returns to /home',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.homeRoute);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        AppRouter.navigateFromNotification(
          AppRouter.leaderboardRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();

        expect(find.text('Leaderboard Screen'), findsOneWidget);
        expect(router.canPop(), isTrue);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Home Tab'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping /streak notification while already on /streak over /home does not duplicate route',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.homeRoute);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        AppRouter.navigateFromNotification(
          AppRouter.streakRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();
        expect(find.text('Streak Screen'), findsOneWidget);

        // Tap same notification again.
        AppRouter.navigateFromNotification(
          AppRouter.streakRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();

        // Single back press returns straight to Home Tab.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Home Tab'), findsOneWidget);
      },
    );

    testWidgets(
      'root shell tab notification switches directly to /ranks',
      (tester) async {
        final router = buildTestRouter(initialLocation: AppRouter.homeRoute);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        AppRouter.navigateFromNotification(
          AppRouter.ranksRoute,
          targetRouter: router,
        );
        await tester.pumpAndSettle();

        expect(find.text('Ranks Tab'), findsOneWidget);
      },
    );
  });

  group('AppRouter.resolveRedirectForState (pre-auth prologue flow)', () {
    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await OnboardingService.resetOnboarding();
      await WelcomeSetupService.resetSetup();
      await PreAuthOnboardingCache.clear();
      AppRouter.pendingDeepLink = null;
    });

    tearDown(() async {
      await OnboardingService.resetOnboarding();
      await WelcomeSetupService.resetSetup();
      await PreAuthOnboardingCache.clear();
      AppRouter.pendingDeepLink = null;
    });

    test(
      'resumes unauthenticated prologue across WelcomeSetup -> EggChallenge -> Hatching -> SignUp while preserving deep link',
      () async {
        await OnboardingService.completeOnboarding();

        // Trying to visit /home before WelcomeSetup redirects to /welcome-setup
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.welcomeSetupRoute,
        );

        // WelcomeSetup, EggChallenge, and Hatching are allowed unauthenticated
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.welcomeSetupRoute),
            authState: const AuthState.unauthenticated(),
          ),
          isNull,
        );

        await WelcomeSetupService.completeSetup();
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.eggChallengeRoute,
        );

        await PreAuthOnboardingCache.savePlacementResult(
          PlacementEngine.fromManualTier(SkillTier.intermediate),
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.hatchingRoute,
        );

        // Invite deep link is preserved during unauth prologue
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/invite/VOWL-7K9A'),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.hatchingRoute,
        );
        expect(AppRouter.pendingDeepLink, '/invite/VOWL-7K9A');

        await PreAuthOnboardingCache.markHatchingCompleted();
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/home'),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.saveProgressRoute,
        );
      },
    );

    test(
      'routes newly signed-up user straight to /home when prologue hatching already finished',
      () async {
        await OnboardingService.completeOnboarding();
        await WelcomeSetupService.completeSetup();
        await PreAuthOnboardingCache.savePlacementResult(
          PlacementEngine.fromManualTier(SkillTier.advanced),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();

        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final googleInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime).thenReturn(now);
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => fbUser.emailVerified).thenReturn(true);
        when(() => fbUser.providerData).thenReturn([googleInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);
        when(() => fbUser.displayName).thenReturn('Aria');

        final newUser = AuthState.authenticated(
          const UserEntity(
            id: 'g-new',
            email: 'aria@gmail.com',
            displayName: 'Aria',
            isEmailVerified: true,
          ),
        );

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse('/signup'),
            authState: newUser,
            firebaseUser: fbUser,
          ),
          AppRouter.homeRoute,
        );
      },
    );

    test(
      'resolvePostOAuthNewUserRoute goes to /home when prologue hatching already synced and avoids replay',
      () async {
        // Case 1: Fresh Google Sign-In before WelcomeSetup -> starts at WelcomeSetup
        expect(
          AppRouter.resolvePostOAuthNewUserRoute(userName: 'Maya'),
          '${AppRouter.welcomeSetupRoute}?name=Maya',
        );

        // Case 2: User completed Onboarding -> WelcomeSetup -> EggChallenge -> Hatching -> Google Sign-In
        await OnboardingService.completeOnboarding();
        await WelcomeSetupService.completeSetup();
        await PreAuthOnboardingCache.savePlacementResult(
          PlacementEngine.fromManualTier(SkillTier.advanced),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();
        await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);

        expect(
          AppRouter.resolvePostOAuthNewUserRoute(userName: 'Maya'),
          AppRouter.homeRoute,
        );

        // Regression: while AuthBloc finishes emitting authenticated on the frame
        // after clear(markSyncedIfHatched: true), navigating to /home must NEVER
        // bounce backwards to /egg-challenge or /hatching.
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.homeRoute),
            authState: const AuthState.unauthenticated(),
          ),
          AppRouter.saveProgressRoute,
        );

        // If an already-authenticated user signed in BEFORE hatching and just
        // finished WelcomeSetupPage (so hasCompletedWelcomeSetup is true, but
        // hasCompletedOrSyncedHatching is false and vowlMascot/progress is
        // still empty), /egg-challenge MUST remain allowed so they can hatch!
        await PreAuthOnboardingCache.clear();
        final postWelcomeUnhatchedUser = AuthState.authenticated(
          const UserEntity(
            id: 'g-pre-hatch',
            email: 'newbie@gmail.com',
            displayName: 'Newbie',
            isEmailVerified: true,
            hasCompletedWelcomeSetup: true,
            coins: 0,
          ),
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.eggChallengeRoute),
            authState: postWelcomeUnhatchedUser,
          ),
          isNull,
        );

        // Once they DO have a hatched mascot (or synced/completed hatching),
        // prologue routes redirect straight to /home so EggChallenge never
        // replays twice.
        final hatchedUserState = AuthState.authenticated(
          const UserEntity(
            id: 'g-hatched',
            email: 'maya@gmail.com',
            displayName: 'Maya',
            isEmailVerified: true,
            hasCompletedWelcomeSetup: true,
            vowlMascot: 'vowl_prime',
            coins: 75,
          ),
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.eggChallengeRoute),
            authState: hatchedUserState,
          ),
          AppRouter.homeRoute,
        );
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.hatchingRoute),
            authState: hatchedUserState,
          ),
          AppRouter.homeRoute,
        );

        // And even before vowlMascot is populated in memory, having local
        // synced-hatching flag true also prevents prologue replay on /egg-challenge.
        await PreAuthOnboardingCache.savePlacementResult(
          PlacementEngine.fromManualTier(SkillTier.intermediate),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();
        await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.eggChallengeRoute),
            authState: postWelcomeUnhatchedUser,
          ),
          AppRouter.homeRoute,
        );
      },
    );

    test(
      'routes signed-out and deleted-account sessions directly to /login and clears deep links during logout',
      () async {
        // Clear pendingDeepLink cleanly during loggingOut transition.
        AppRouter.pendingDeepLink = '/duel/ROOM555';
        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.settingsRoute),
            authState: const AuthState.unknown().copyWith(
              status: AuthStatus.loggingOut,
            ),
          ),
          isNull,
        );
        expect(AppRouter.pendingDeepLink, isNull);

        // After Sign Out or Account Deletion, onboarding and auth-session flags
        // are both set while WelcomeSetup/PreAuth caches are reset.
        await OnboardingService.completeOnboarding();
        await OnboardingService.markAuthSessionCompleted();
        await WelcomeSetupService.resetSetup();
        await PreAuthOnboardingCache.clear();

        for (final path in [
          AppRouter.settingsRoute,
          AppRouter.verifyEmailRoute,
          AppRouter.homeRoute,
        ]) {
          expect(
            AppRouter.resolveRedirectForState(
              uri: Uri.parse(path),
              authState: const AuthState.unauthenticated(),
            ),
            AppRouter.loginRoute,
            reason: 'Unauthenticated signed-out/deleted path $path must go to /login',
          );
        }

        // Brand-new Google / email signup initiated from /login still enters
        // WelcomeSetup -> EggChallenge -> Hatching cleanly.
        final fbUser = _MockFirebaseUser();
        final metadata = _MockUserMetadata();
        final googleInfo = _MockUserInfo();
        final now = DateTime.now();

        when(() => metadata.creationTime).thenReturn(now);
        when(() => metadata.lastSignInTime).thenReturn(now);
        when(() => googleInfo.providerId).thenReturn('google.com');
        when(() => fbUser.emailVerified).thenReturn(true);
        when(() => fbUser.providerData).thenReturn([googleInfo]);
        when(() => fbUser.metadata).thenReturn(metadata);
        when(() => fbUser.displayName).thenReturn('FreshStart');

        expect(
          AppRouter.resolveRedirectForState(
            uri: Uri.parse(AppRouter.loginRoute),
            authState: AuthState.authenticated(
              const UserEntity(
                id: 'fresh-1',
                email: 'fresh@gmail.com',
                displayName: 'FreshStart',
                isEmailVerified: true,
              ),
            ),
            firebaseUser: fbUser,
          ),
          '${AppRouter.welcomeSetupRoute}?name=FreshStart',
        );
      },
    );
  });
}

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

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
}

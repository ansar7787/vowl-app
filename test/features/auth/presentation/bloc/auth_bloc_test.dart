import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/usecases/usecase.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/features/auth/domain/usecases/get_user_stream.dart';
import 'package:vowl/features/auth/domain/usecases/log_out.dart';
import 'package:vowl/features/auth/domain/usecases/reload_user.dart';
import 'package:vowl/features/auth/domain/usecases/delete_account.dart';
import 'package:vowl/features/auth/domain/usecases/forgot_password.dart';
import 'package:vowl/features/auth/domain/usecases/get_current_user.dart';
import 'package:vowl/features/auth/domain/usecases/send_email_verification.dart';
import 'package:vowl/features/auth/domain/usecases/update_user.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockGetUserStream extends Mock implements GetUserStream {}

class MockLogOut extends Mock implements LogOut {}

class MockReloadUser extends Mock implements ReloadUser {}

class MockDeleteAccount extends Mock implements DeleteAccount {}

class MockForgotPassword extends Mock implements ForgotPassword {}

class MockGetCurrentUser extends Mock implements GetCurrentUser {}

class MockSendEmailVerification extends Mock implements SendEmailVerification {}

class MockUpdateUser extends Mock implements UpdateUser {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

class MockNotificationService extends Mock implements NotificationService {}

class FakeNoParams extends Fake implements NoParams {}

class FakeUpdateUserParams extends Fake implements UpdateUserParams {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(FakeUpdateUserParams());
  });

  late AuthBloc bloc;
  late MockGetUserStream mockGetUserStream;
  late MockLogOut mockLogOut;
  late MockReloadUser mockReloadUser;
  late MockDeleteAccount mockDeleteAccount;
  late MockForgotPassword mockForgotPassword;
  late MockGetCurrentUser mockGetCurrentUser;
  late MockSendEmailVerification mockSendEmailVerification;
  late MockUpdateUser mockUpdateUser;
  late MockNetworkInfo mockNetworkInfo;
  late MockNotificationService mockNotificationService;
  late StreamController<UserEntity?> userStreamController;

  final tUser = UserEntity(
    id: '1',
    email: 'test@vowl.com',
    displayName: 'Test User',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await WelcomeSetupService.resetSetup();
    await OnboardingService.resetOnboarding();
    mockNotificationService = MockNotificationService();
    when(
      () => mockNotificationService.cancelAllReminders(),
    ).thenAnswer((_) async {});
    when(
      () => mockNotificationService.unregisterUserOnLogout(),
    ).thenAnswer((_) async {});
    if (di.sl.isRegistered<NotificationService>()) {
      di.sl.unregister<NotificationService>();
    }
    di.sl.registerLazySingleton<NotificationService>(
      () => mockNotificationService,
    );

    mockNetworkInfo = MockNetworkInfo();
    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
    mockGetUserStream = MockGetUserStream();
    mockLogOut = MockLogOut();
    mockReloadUser = MockReloadUser();
    mockDeleteAccount = MockDeleteAccount();
    mockForgotPassword = MockForgotPassword();
    mockGetCurrentUser = MockGetCurrentUser();
    mockSendEmailVerification = MockSendEmailVerification();
    mockUpdateUser = MockUpdateUser();

    userStreamController = StreamController<UserEntity?>();

    when(() => mockNetworkInfo.setPremiumOverride(any())).thenReturn(null);
    when(() => mockUpdateUser(any())).thenAnswer((_) async => const Right(null));

    when(
      () => mockGetUserStream(),
    ).thenAnswer((_) => userStreamController.stream);

    bloc = AuthBloc(
      getUserStream: mockGetUserStream,
      logOut: mockLogOut,
      reloadUser: mockReloadUser,
      deleteAccount: mockDeleteAccount,
      forgotPassword: mockForgotPassword,
      getCurrentUser: mockGetCurrentUser,
      sendEmailVerification: mockSendEmailVerification,
      updateUser: mockUpdateUser,
      networkInfo: mockNetworkInfo,
    );
  });

  tearDown(() async {
    TtsVoiceHelper.invalidatePresetCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await WelcomeSetupService.resetSetup();
    await OnboardingService.resetOnboarding();
    if (di.sl.isRegistered<NotificationService>()) {
      di.sl.unregister<NotificationService>();
    }
    userStreamController.close();
    bloc.close();
  });

  test('initial state should be unknown', () {
    expect(bloc.state, const AuthState.unknown());
  });

  group('AuthUserChanged', () {
    blocTest<AuthBloc, AuthState>(
      'should emit [unauthenticated] when user stream emits null',
      build: () => bloc,
      act: (bloc) => userStreamController.add(null),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'should emit [authenticated] when user stream emits user',
      build: () => bloc,
      act: (bloc) => userStreamController.add(tUser),
      expect: () => [AuthState.authenticated(tUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'should preserve optimistic level progress when user stream emits update',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(
          completedLevels: {
            'trueFalseReading': [1],
          },
          unlockedLevels: {'trueFalseReading': 2},
        ),
      ),
      act: (bloc) => userStreamController.add(tUser),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.unlockedLevels['trueFalseReading'],
              'unlockedLevels',
              2,
            )
            .having(
              (s) => s.user?.completedLevels['trueFalseReading'],
              'completedLevels',
              [1],
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should preserve displayName and photoUrl when remote snapshot has null or empty identity',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(
          coins: 10,
          displayName: 'Real Name',
          photoUrl: 'https://example.com/avatar.png',
        ),
      ),
      act: (bloc) => userStreamController.add(
        tUser.copyWith(coins: 20, displayName: null, photoUrl: null),
      ),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.coins, 'coins', 20)
            .having((s) => s.user?.displayName, 'displayName', 'Real Name')
            .having(
              (s) => s.user?.photoUrl,
              'photoUrl',
              'https://example.com/avatar.png',
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should correctly update coins when spent (coins decreased in remote snapshot)',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser.copyWith(coins: 150)),
      act: (bloc) => userStreamController.add(tUser.copyWith(coins: 0)),
      expect: () => [
        isA<AuthState>().having((s) => s.user?.coins, 'coins', 0),
      ],
    );
  });

  group('AuthLogoutRequested', () {
    blocTest<AuthBloc, AuthState>(
      'should emit [loggingOut, unauthenticated] and call logOut',
      build: () {
        when(
          () => mockLogOut(any()),
        ).thenAnswer((_) async => const Right(null));
        return bloc;
      },
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.loggingOut,
        ),
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.unauthenticated,
        ),
      ],
      verify: (_) {
        verify(() => mockLogOut(any())).called(1);
        expect(OnboardingService.hasCompletedAuthSessionCached, isTrue);
      },
    );

    test(
      'preserves user-scoped vowl_sequence, daily_words, and scan/photo keys across logout',
      () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'vowl_sequence_completed_rapid_recall_user_1',
          '2026-11-05',
        );
        await prefs.setString(
          'daily_words_user_1_last_completed_date',
          '2026-11-05',
        );
        await prefs.setStringList('scan_saved_snippets', [
          'snippet_1',
          'snippet_2',
        ]);
        await prefs.setString('transient_session_secret', 'secret123');

        when(
          () => mockLogOut(any()),
        ).thenAnswer((_) async => const Right(null));

        bloc.add(const AuthLogoutRequested());
        await untilCalled(() => mockLogOut(any()));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          prefs.getString('vowl_sequence_completed_rapid_recall_user_1'),
          equals('2026-11-05'),
        );
        expect(
          prefs.getString('daily_words_user_1_last_completed_date'),
          equals('2026-11-05'),
        );
        expect(
          prefs.getStringList('scan_saved_snippets'),
          equals(['snippet_1', 'snippet_2']),
        );
        expect(prefs.getString('transient_session_secret'), isNull);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'should emit [loggingOut, authenticated] with network-unreachable if offline',
      build: () {
        when(
          () => mockNetworkInfo.hasRealConnection,
        ).thenAnswer((_) async => false);
        return bloc;
      },
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.loggingOut,
        ),
        isA<AuthState>()
            .having((s) => s.status, 'status', AuthStatus.authenticated)
            .having(
              (s) => s.message,
              'message',
              'auth.error.network_unreachable',
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should ignore intermediate AuthUserChanged events while status is loggingOut',
      build: () {
        when(() => mockLogOut(any())).thenAnswer((_) async {
          // Simulate slow logout during which an asynchronous Firestore snapshot arrives
          bloc.add(AuthUserChanged(tUser));
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const Right(null);
        });
        return bloc;
      },
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      wait: const Duration(milliseconds: 100),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.loggingOut,
        ),
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.unauthenticated,
        ),
      ],
    );
  });

  group('AuthDeleteAccountRequested', () {
    blocTest<AuthBloc, AuthState>(
      'should emit [loggingOut, unauthenticated] with success message when delete succeeds',
      build: () {
        when(() => mockDeleteAccount(any())).thenAnswer(
          (_) async =>
              const Right<Failure, void>(null) as Either<Failure, void>,
        );
        when(() => mockLogOut(any())).thenAnswer(
          (_) async =>
              const Right<Failure, void>(null) as Either<Failure, void>,
        );
        return bloc;
      },
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.loggingOut,
        ),
        isA<AuthState>()
            .having((s) => s.status, 'status', AuthStatus.unauthenticated)
            .having(
              (s) => s.message,
              'message',
              'settings_dialogs.account_deleted_success',
            ),
      ],
      verify: (_) {
        verify(() => mockDeleteAccount(any())).called(1);
        expect(OnboardingService.hasCompletedAuthSessionCached, isTrue);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'should emit [loggingOut, authenticated] with network-unreachable when offline',
      build: () {
        when(
          () => mockNetworkInfo.hasRealConnection,
        ).thenAnswer((_) async => false);
        return bloc;
      },
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(const AuthDeleteAccountRequested()),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.status,
          'status',
          AuthStatus.loggingOut,
        ),
        isA<AuthState>()
            .having((s) => s.status, 'status', AuthStatus.authenticated)
            .having(
              (s) => s.message,
              'message',
              'auth.error.network_unreachable',
            ),
      ],
    );
  });

  group('AuthLevelCompletedOptimistic', () {
    blocTest<AuthBloc, AuthState>(
      'should optimistically add level to completedLevels and increment unlockedLevels',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(
        const AuthLevelCompletedOptimistic(
          gameType: 'trueFalseReading',
          level: 1,
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.completedLevels['trueFalseReading'],
              'completedLevels',
              [1],
            )
            .having(
              (s) => s.user?.unlockedLevels['trueFalseReading'],
              'unlockedLevels',
              2,
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'should optimistically increment totalExp and coins when provided',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(
        const AuthLevelCompletedOptimistic(
          gameType: 'speedChallenge',
          level: 1,
          xp: 15,
          coins: 10,
          stars: 3,
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.completedLevels['speedChallenge'],
              'completedLevels',
              [1],
            )
            .having(
              (s) => s.user?.totalExp,
              'totalExp',
              tUser.totalExp + 15,
            )
            .having(
              (s) => s.user?.coins,
              'coins',
              tUser.coins + 10,
            ),
      ],
    );
  });

  group('AuthRefreshUser', () {
    blocTest<AuthBloc, AuthState>(
      'should refresh user and preserve optimistic level unlocks',
      build: () {
        when(
          () => mockGetCurrentUser(any()),
        ).thenAnswer((_) async => Right(tUser));
        return bloc;
      },
      seed: () => AuthState.authenticated(
        tUser.copyWith(
          completedLevels: {
            'trueFalseReading': [1],
          },
          unlockedLevels: {'trueFalseReading': 2},
        ),
      ),
      act: (bloc) => bloc.add(const AuthRefreshUser()),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.unlockedLevels['trueFalseReading'],
              'unlockedLevels',
              2,
            )
            .having(
              (s) => s.user?.completedLevels['trueFalseReading'],
              'completedLevels',
              [1],
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthClearMessage clears the transient message in AuthState',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser,
      ).copyWith(message: () => 'auth.error.network_unreachable'),
      act: (bloc) => bloc.add(const AuthClearMessage()),
      expect: () => [
        isA<AuthState>().having((s) => s.message, 'message', isNull),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthCoinsAwardedOptimistic increments coins and prepends coinHistory',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(coins: 100, coinHistory: []),
      ),
      act: (bloc) => bloc.add(
        const AuthCoinsAwardedOptimistic(
          amount: 25,
          titleKey: 'daily_mystery_chest',
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.coins, 'coins', 125)
            .having((s) => s.user?.coinHistory.length, 'coinHistory length', 1)
            .having(
              (s) => s.user?.coinHistory.first['titleKey'],
              'titleKey',
              'daily_mystery_chest',
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthCoinsRollback decrements coins on failed backend update',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(
          coins: 125,
          coinHistory: [
            {'titleKey': 'daily_mystery_chest', 'amount': 25},
          ],
        ),
      ),
      act: (bloc) => bloc.add(const AuthCoinsRollback(25)),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.coins, 'coins', 100)
            .having((s) => s.user?.coinHistory, 'coinHistory', isEmpty),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthHintConsumedOptimistic decrements hintCount and caches user',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(hintCount: 3, isPremium: false),
      ),
      act: (bloc) => bloc.add(const AuthHintConsumedOptimistic()),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.hintCount, 'hintCount', 2),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthHintConsumedOptimistic does not decrement hintCount for premium user',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(hintCount: 3, isPremium: true),
      ),
      act: (bloc) => bloc.add(const AuthHintConsumedOptimistic()),
      expect: () => [],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthHintRollback increments hintCount on failed backend transaction',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(hintCount: 2, isPremium: false),
      ),
      act: (bloc) => bloc.add(const AuthHintRollback()),
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.hintCount, 'hintCount', 3),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthPhaseCompleted records completed phase into phaseProgress',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(
        const AuthPhaseCompleted(
          gameType: 'flashcards',
          level: 1,
          phase: 'learn',
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.getCompletedPhases('flashcards', 1),
              'completedPhases',
              {'learn'},
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthLevelCompletedOptimistic automatically marks all 3 phases completed',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(
        const AuthLevelCompletedOptimistic(
          gameType: 'flashcards',
          level: 1,
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.getCompletedPhases('flashcards', 1),
              'completedPhases',
              {'learn', 'practice', 'mastery'},
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthLevelCompletedOptimistic does not record phaseProgress for single-phase games',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      act: (bloc) => bloc.add(
        const AuthLevelCompletedOptimistic(
          gameType: 'grammarQuest',
          level: 1,
        ),
      ),
      expect: () => [
        isA<AuthState>()
            .having(
              (s) => s.user?.getCompletedPhases('grammarQuest', 1),
              'completedPhases',
              isEmpty,
            ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'AuthUpdateUserPreferencesRequested preserves prior cache for diff before invoking UpdateUser',
      build: () => bloc,
      seed: () => AuthState.authenticated(tUser),
      setUp: () async {
        await AuthLocalDataSourceImpl().cacheUser(
          UserModel.fromEntity(tUser),
        );
        when(() => mockUpdateUser(any())).thenAnswer((_) async {
          // Critical invariant: cache must still hold pre-update user so
          // UserRepositoryImpl.updateUser computes a non-empty Firestore diff.
          final cachedAtWrite = await AuthLocalDataSourceImpl().getCachedUser();
          expect(cachedAtWrite?.hasCompletedWelcomeSetup, isFalse);
          expect(cachedAtWrite?.appLocale, isNull);
          return const Right(null);
        });
      },
      act: (bloc) async {
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            appLocale: 'hi',
            translationTargetLang: 'es',
            ttsVoicePreset: 'indian_english',
            hasCompletedWelcomeSetup: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        // Repeating the identical values should be a zero-write no-op
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            appLocale: 'hi',
            translationTargetLang: 'es',
            ttsVoicePreset: 'indian_english',
            hasCompletedWelcomeSetup: true,
          ),
        );
      },
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.appLocale, 'appLocale', 'hi')
            .having(
              (s) => s.user?.translationTargetLang,
              'translationTargetLang',
              'es',
            )
            .having((s) => s.user?.ttsVoicePreset, 'ttsVoicePreset', 'indian_english')
            .having(
              (s) => s.user?.hasCompletedWelcomeSetup,
              'hasCompletedWelcomeSetup',
              isTrue,
            ),
      ],
      verify: (_) {
        verify(() => mockUpdateUser(any())).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'AuthUserChanged restores synced remote preferences onto fresh install before emitting authenticated',
      build: () => bloc,
      act: (bloc) => userStreamController.add(
        tUser.copyWith(
          appLocale: 'hi',
          translationTargetLang: 'es',
          ttsVoicePreset: 'british_accent',
          hasCompletedWelcomeSetup: true,
        ),
      ),
      expect: () => [
        isA<AuthState>().having(
          (s) => s.user?.hasCompletedWelcomeSetup,
          'hasCompletedWelcomeSetup',
          isTrue,
        ),
      ],
      verify: (_) async {
        final prefs = await SharedPreferences.getInstance();
        expect(WelcomeSetupService.isCompletedCached, isTrue);
        expect(prefs.getString('vowl_app_locale'), 'hi');
        expect(prefs.getString('translation_target_lang'), 'es');
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          TtsVoicePreset.britishAccent,
        );
        verifyNever(() => mockUpdateUser(any()));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'AuthUpdateUserPreferencesRequested credits egg hatch starterCoins idempotently for brand-new users',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(coins: 0, totalExp: 0, hasCompletedWelcomeSetup: false),
      ),
      setUp: () async {
        await AuthLocalDataSourceImpl().cacheUser(
          UserModel.fromEntity(
            tUser.copyWith(coins: 0, totalExp: 0, hasCompletedWelcomeSetup: false),
          ),
        );
      },
      act: (bloc) async {
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            hasCompletedWelcomeSetup: true,
            skillTier: 'advanced',
            placementScore: 90,
            vowlMascot: 'silver_wing',
            starterCoins: 100,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        // Second dispatch must never double-credit starter coins
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            hasCompletedWelcomeSetup: true,
            starterCoins: 100,
          ),
        );
      },
      expect: () => [
        isA<AuthState>()
            .having((s) => s.user?.coins, 'coins', 100)
            .having(
              (s) => s.user?.hasCompletedWelcomeSetup,
              'hasCompletedWelcomeSetup',
              isTrue,
            )
            .having(
              (s) => s.user?.coinHistory.first['titleKey'],
              'ledger titleKey',
              'coin_history.egg_hatch_starter_bonus',
            )
            .having(
              (s) => s.user?.coinHistory.first['amount'],
              'ledger amount',
              100,
            ),
      ],
      verify: (_) {
        verify(() => mockUpdateUser(any())).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'AuthUpdateUserPreferencesRequested manages per-buddy custom nicknames and reset independently',
      build: () => bloc,
      seed: () => AuthState.authenticated(
        tUser.copyWith(vowlMascot: 'vowl_prime'),
      ),
      act: (bloc) async {
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            buddyNickname: 'Bro',
            buddyNicknameTargetMascotId: 'vowl_prime',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            buddyNickname: 'Nila',
            buddyNicknameTargetMascotId: 'crystal_swan',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(
          const AuthUpdateUserPreferencesRequested(
            clearBuddyNickname: true,
            buddyNicknameTargetMascotId: 'vowl_prime',
          ),
        );
      },
      expect: () => [
        isA<AuthState>().having(
          (s) => s.user?.buddyNicknames,
          'renamed Ollie',
          const {'vowl_prime': 'Bro'},
        ),
        isA<AuthState>().having(
          (s) => s.user?.buddyNicknames,
          'renamed Luna too',
          const {'vowl_prime': 'Bro', 'crystal_swan': 'Nila'},
        ),
        isA<AuthState>().having(
          (s) => s.user?.buddyNicknames,
          'reset Ollie only',
          const {'crystal_swan': 'Nila'},
        ),
      ],
    );
  });
}

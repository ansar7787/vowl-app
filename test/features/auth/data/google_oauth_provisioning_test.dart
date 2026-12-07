import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:vowl/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockAuthLocalDataSource extends Mock implements AuthLocalDataSource {}

class _MockFirebaseAuth extends Mock implements fb.FirebaseAuth {}

class _MockFirebaseUser extends Mock implements fb.User {}

class _MockUserMetadata extends Mock implements fb.UserMetadata {}

class _MockUserInfo extends Mock implements fb.UserInfo {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _MockCollectionRef extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockDocumentRef extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(
      UserModel.fromMap({
        'id': 'fallback',
        'email': 'fallback@example.com',
      }),
    );
    registerFallbackValue(SetOptions(merge: true));
  });

  group('AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser', () {
    test('classifies brand-new Google user without Firestore doc as new', () {
      expect(
        AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
          additionalUserInfoIsNew: true,
          docExists: false,
          existingData: null,
        ),
        isTrue,
      );
    });

    test('classifies brand-new Google user with FCM stub doc as new', () {
      expect(
        AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
          additionalUserInfoIsNew: true,
          docExists: true,
          existingData: {'fcmToken': 'abc', 'platform': 'android'},
        ),
        isTrue,
      );
    });

    test(
      'classifies brand-new Google Auth account as new even if minimal email/login stub landed early',
      () {
        expect(
          AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
            additionalUserInfoIsNew: true,
            docExists: true,
            existingData: {
              'email': 'new@gmail.com',
              'coins': 0,
              'totalExp': 0,
              'lastLoginDate': DateTime.now().toIso8601String(),
            },
          ),
          isTrue,
        );
      },
    );

    test('NEVER classifies returning Google user as new even with 0 coins', () {
      expect(
        AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
          additionalUserInfoIsNew: false,
          docExists: true,
          existingData: {
            'email': 'returning@gmail.com',
            'coins': 0,
            'totalExp': 0,
            'lastLoginDate': DateTime(2026, 1, 1).toIso8601String(),
          },
        ),
        isFalse,
      );
    });

    test(
      'NEVER double-credits when starter bonus was already claimed or XP > 0',
      () {
        expect(
          AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
            additionalUserInfoIsNew: true,
            docExists: true,
            existingData: {
              'email': 'user@gmail.com',
              'coins': 0,
              'totalExp': 0,
              'coinHistory': [
                {'titleKey': 'coin_history.egg_hatch_starter_bonus', 'amount': 75},
              ],
            },
          ),
          isFalse,
        );
        expect(
          AuthRemoteDataSourceImpl.classifyGoogleSignInNewUser(
            additionalUserInfoIsNew: true,
            docExists: true,
            existingData: {'coins': 0, 'totalExp': 120},
          ),
          isFalse,
        );
      },
    );
  });

  group('AuthRepositoryImpl.logInWithGoogle pre-auth 75-coin provisioning', () {
    late _MockAuthRemoteDataSource mockRemote;
    late _MockAuthLocalDataSource mockLocal;
    late _MockFirebaseAuth mockAuth;
    late _MockFirebaseUser mockUser;
    late _MockUserMetadata mockMetadata;
    late _MockUserInfo mockProviderInfo;
    late _MockFirebaseFirestore mockFirestore;
    late _MockCollectionRef mockCollection;
    late _MockDocumentRef mockDocRef;
    late _MockDocumentSnapshot mockDocSnapshot;
    late _MockFirebaseMessaging mockMessaging;
    late StreamController<fb.User?> authChangesController;
    late StreamController<DocumentSnapshot<Map<String, dynamic>>>
    docSnapshotsController;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await PreAuthOnboardingCache.clear();
      WelcomeSetupService.refreshCacheFromValue(false);

      mockRemote = _MockAuthRemoteDataSource();
      mockLocal = _MockAuthLocalDataSource();
      mockAuth = _MockFirebaseAuth();
      mockUser = _MockFirebaseUser();
      mockMetadata = _MockUserMetadata();
      mockProviderInfo = _MockUserInfo();
      mockFirestore = _MockFirebaseFirestore();
      mockCollection = _MockCollectionRef();
      mockDocRef = _MockDocumentRef();
      mockDocSnapshot = _MockDocumentSnapshot();
      mockMessaging = _MockFirebaseMessaging();
      authChangesController = StreamController<fb.User?>.broadcast();
      docSnapshotsController =
          StreamController<DocumentSnapshot<Map<String, dynamic>>>.broadcast();

      when(() => mockAuth.currentUser).thenReturn(null);
      when(() => mockAuth.userChanges()).thenAnswer((_) => authChangesController.stream);
      when(() => mockUser.uid).thenReturn('google-uid-123');
      when(() => mockUser.email).thenReturn('fresh@gmail.com');
      when(() => mockUser.displayName).thenReturn('Fresh Learner');
      when(() => mockUser.photoURL).thenReturn(null);
      when(() => mockUser.emailVerified).thenReturn(true);
      when(() => mockUser.metadata).thenReturn(mockMetadata);
      when(() => mockMetadata.creationTime).thenReturn(DateTime.now());
      when(() => mockMetadata.lastSignInTime).thenReturn(DateTime.now());
      when(() => mockProviderInfo.providerId).thenReturn('google.com');
      when(() => mockProviderInfo.displayName).thenReturn('Fresh Learner');
      when(() => mockProviderInfo.photoURL).thenReturn(null);
      when(() => mockUser.providerData).thenReturn([mockProviderInfo]);
      when(() => mockUser.reload()).thenAnswer((_) async {});

      when(() => mockFirestore.collection('users')).thenReturn(mockCollection);
      when(() => mockCollection.doc('google-uid-123')).thenReturn(mockDocRef);
      when(() => mockDocRef.get(any())).thenAnswer((_) async => mockDocSnapshot);
      when(() => mockDocRef.get()).thenAnswer((_) async => mockDocSnapshot);
      when(() => mockDocRef.set(any(), any())).thenAnswer((_) async {});
      when(
        () => mockDocRef.snapshots(includeMetadataChanges: any(named: 'includeMetadataChanges')),
      ).thenAnswer((_) => docSnapshotsController.stream);

      when(() => mockLocal.cacheUser(any())).thenAnswer((_) async {});
      when(() => mockLocal.getCachedUser()).thenAnswer((_) async => null);
      when(() => mockLocal.clearCachedUser()).thenAnswer((_) async {});
    });

    tearDown(() async {
      await authChangesController.close();
      await docSnapshotsController.close();
    });

    test(
      'blocks premature minimalUser(coins: 0) stream emission and guarantees 75 coins for new Google user after Intermediate hatching',
      () async {
        // Arrange: User finished Intermediate Egg Challenge (75 coins) + Hatching
        await PreAuthOnboardingCache.savePlacementResult(
          const PlacementResult(
            tier: SkillTier.intermediate,
            score: 72,
            matchedMascotId: 'neon_parrot',
            starterCoins: 75,
            wasSkipped: false,
          ),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();
        await WelcomeSetupService.completeSetup();

        final repo = AuthRepositoryImpl(
          remoteDataSource: mockRemote,
          localDataSource: mockLocal,
          firebaseAuth: mockAuth,
          firestore: mockFirestore,
          firebaseMessaging: mockMessaging,
        );

        final emittedUsers = <UserEntity?>[];
        final sub = repo.user.listen(emittedUsers.add);

        // Simulate remote signInWithCredential firing userChanges mid-OAuth,
        // clearing PreAuthOnboardingCache on success, and Firestore read falling back.
        when(() => mockRemote.logInWithGoogle()).thenAnswer((_) async {
          when(() => mockAuth.currentUser).thenReturn(mockUser);
          authChangesController.add(mockUser);
          await Future<void>.delayed(Duration.zero);
          await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
          return true;
        });
        when(() => mockDocSnapshot.exists).thenReturn(false);
        when(() => mockDocSnapshot.data()).thenReturn(null);

        final result = await repo.logInWithGoogle();
        await Future<void>.delayed(Duration.zero);

        expect(result.isRight(), isTrue);
        expect(result.getOrElse(() => false), isTrue);

        // First non-null emitted user MUST already have 75 coins (never a 0-coin flash!)
        final nonNullEmissions = emittedUsers.whereType<UserEntity>().toList();
        expect(nonNullEmissions, isNotEmpty);
        expect(nonNullEmissions.first.coins, equals(75));
        expect(nonNullEmissions.first.vowlMascot, equals('neon_parrot'));
        expect(nonNullEmissions.first.skillTier, equals('intermediate'));
        expect(nonNullEmissions.first.hasCompletedWelcomeSetup, isTrue);
        expect(
          nonNullEmissions.first.coinHistory.any(
            (e) => e['titleKey'] == 'coin_history.egg_hatch_starter_bonus',
          ),
          isTrue,
        );

        // Local cache was updated with 75 coins
        final cached =
            verify(() => mockLocal.cacheUser(captureAny())).captured.last
                as UserModel;
        expect(cached.coins, equals(75));

        await sub.cancel();
        repo.dispose();
      },
    );

    test(
      'self-heals 75 coins if remote Firestore doc landed with coins: 0 for brand-new Google user',
      () async {
        await PreAuthOnboardingCache.savePlacementResult(
          const PlacementResult(
            tier: SkillTier.intermediate,
            score: 70,
            matchedMascotId: 'neon_parrot',
            starterCoins: 75,
            wasSkipped: false,
          ),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();
        await WelcomeSetupService.completeSetup();

        final repo = AuthRepositoryImpl(
          remoteDataSource: mockRemote,
          localDataSource: mockLocal,
          firebaseAuth: mockAuth,
          firestore: mockFirestore,
          firebaseMessaging: mockMessaging,
        );

        final emittedUsers = <UserEntity?>[];
        final sub = repo.user.listen(emittedUsers.add);

        when(() => mockRemote.logInWithGoogle()).thenAnswer((_) async {
          when(() => mockAuth.currentUser).thenReturn(mockUser);
          await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
          return true;
        });
        when(() => mockDocSnapshot.exists).thenReturn(true);
        when(() => mockDocSnapshot.id).thenReturn('google-uid-123');
        when(() => mockDocSnapshot.data()).thenReturn({
          'email': 'fresh@gmail.com',
          'displayName': 'Fresh Learner',
          'coins': 0,
          'totalExp': 0,
          'coinHistory': const <Map<String, dynamic>>[],
        });

        await repo.logInWithGoogle();
        await Future<void>.delayed(Duration.zero);

        final latest = emittedUsers.whereType<UserEntity>().last;
        expect(latest.coins, equals(75));
        expect(latest.vowlMascot, equals('neon_parrot'));
        expect(latest.skillTier, equals('intermediate'));
        verify(() => mockDocRef.set(any(), any())).called(1);

        await sub.cancel();
        repo.dispose();
      },
    );

    test(
      'existing returning Google user NEVER receives pre-auth 75 starter coins',
      () async {
        await PreAuthOnboardingCache.savePlacementResult(
          const PlacementResult(
            tier: SkillTier.intermediate,
            score: 80,
            matchedMascotId: 'neon_parrot',
            starterCoins: 75,
            wasSkipped: false,
          ),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();

        final repo = AuthRepositoryImpl(
          remoteDataSource: mockRemote,
          localDataSource: mockLocal,
          firebaseAuth: mockAuth,
          firestore: mockFirestore,
          firebaseMessaging: mockMessaging,
        );

        final emittedUsers = <UserEntity?>[];
        final sub = repo.user.listen(emittedUsers.add);

        when(() => mockRemote.logInWithGoogle()).thenAnswer((_) async {
          when(() => mockAuth.currentUser).thenReturn(mockUser);
          await PreAuthOnboardingCache.clear();
          return false; // existing user
        });
        when(() => mockDocSnapshot.exists).thenReturn(true);
        when(() => mockDocSnapshot.id).thenReturn('google-uid-123');
        when(() => mockDocSnapshot.data()).thenReturn({
          'email': 'existing@gmail.com',
          'displayName': 'Existing Learner',
          'coins': 120,
          'totalExp': 450,
          'hasCompletedWelcomeSetup': true,
          'coinHistory': const <Map<String, dynamic>>[],
        });

        final result = await repo.logInWithGoogle();
        await Future<void>.delayed(Duration.zero);

        expect(result.getOrElse(() => true), isFalse);
        final latest = emittedUsers.whereType<UserEntity>().last;
        expect(latest.coins, equals(120));

        await sub.cancel();
        repo.dispose();
      },
    );
  });
}

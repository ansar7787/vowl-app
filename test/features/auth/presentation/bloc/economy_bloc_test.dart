import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/usecases/usecase.dart';
import 'package:vowl/features/auth/domain/usecases/claim_daily_gift.dart';
import 'package:vowl/features/auth/domain/usecases/claim_vip_gift.dart';
import 'package:vowl/features/auth/domain/usecases/purchase_hint.dart';
import 'package:vowl/features/auth/domain/usecases/update_user.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/domain/usecases/claim_daily_chest.dart';
import 'package:vowl/features/auth/domain/usecases/use_hint.dart';
import 'package:vowl/features/auth/domain/usecases/increment_xp.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/error/failures.dart';

import 'package:vowl/core/network/network_info.dart';

class MockNetworkInfo extends Mock implements NetworkInfo {}

class MockUpdateUserCoins extends Mock implements UpdateUserCoins {}

class MockPurchaseHint extends Mock implements PurchaseHint {}

class MockClaimVipGift extends Mock implements ClaimVipGift {}

class MockClaimDailyGift extends Mock implements ClaimDailyGift {}

class MockUpdateUser extends Mock implements UpdateUser {}

class MockClaimDailyChest extends Mock implements ClaimDailyChest {}

class MockUseHint extends Mock implements UseHint {}

class MockIncrementXp extends Mock implements IncrementXp {}

class MockAuthBloc extends Mock implements AuthBloc {}

class FakeNoParams extends Fake implements NoParams {}

class FakeUpdateUserCoinsParams extends Fake implements UpdateUserCoinsParams {}

class FakeIncrementXpParams extends Fake implements IncrementXpParams {}

void main() {
  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(FakeUpdateUserCoinsParams());
    registerFallbackValue(FakeIncrementXpParams());
  });

  late EconomyBloc bloc;
  late MockUpdateUserCoins mockUpdateUserCoins;
  late MockPurchaseHint mockPurchaseHint;
  late MockClaimVipGift mockClaimVipGift;
  late MockClaimDailyGift mockClaimDailyGift;
  late MockUpdateUser mockUpdateUser;
  late MockClaimDailyChest mockClaimDailyChest;
  late MockUseHint mockUseHint;
  late MockIncrementXp mockIncrementXp;
  late MockAuthBloc mockAuthBloc;
  late MockNetworkInfo mockNetworkInfo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockNetworkInfo = MockNetworkInfo();
    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    mockUpdateUserCoins = MockUpdateUserCoins();
    mockPurchaseHint = MockPurchaseHint();
    mockClaimVipGift = MockClaimVipGift();
    mockClaimDailyGift = MockClaimDailyGift();
    mockUpdateUser = MockUpdateUser();
    mockClaimDailyChest = MockClaimDailyChest();
    mockUseHint = MockUseHint();
    mockIncrementXp = MockIncrementXp();
    mockAuthBloc = MockAuthBloc();

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(UserEntity(id: '1', email: 'test@vowl.com')),
    );

    bloc = EconomyBloc(
      updateUserCoins: mockUpdateUserCoins,
      purchaseHint: mockPurchaseHint,
      claimVipGift: mockClaimVipGift,
      claimDailyGift: mockClaimDailyGift,
      updateUser: mockUpdateUser,
      claimDailyChest: mockClaimDailyChest,
      useHint: mockUseHint,
      incrementXp: mockIncrementXp,
      authBloc: mockAuthBloc,
      networkInfo: mockNetworkInfo,
    );
  });

  tearDown(() {
    bloc.close();
  });

  group('EconomyAddCoinsRequested', () {
    blocTest<EconomyBloc, EconomyState>(
      'should call updateUserCoins and emit no message on success',
      build: () {
        when(
          () => mockUpdateUserCoins(any()),
        ).thenAnswer((_) async => const Right(null));
        return bloc;
      },
      act: (bloc) => bloc.add(const EconomyAddCoinsRequested(100)),
      expect: () => [
        const EconomyState(isLoading: true),
        const EconomyState(isLoading: false),
      ],
      verify: (_) {
        verify(() => mockUpdateUserCoins(any())).called(1);
      },
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyClaimDailyChestRequested emits isDailyRewardAvailable: false when already claimed in Firestore',
      build: () {
        when(() => mockClaimDailyChest(any())).thenAnswer(
          (_) async => Left(AuthFailure('daily-chest-already-claimed')),
        );
        return bloc;
      },
      act: (bloc) => bloc.add(const EconomyClaimDailyChestRequested(25)),
      expect: () => [
        const EconomyState(isLoading: true),
        const EconomyState(isLoading: false, isDailyRewardAvailable: false),
      ],
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyClaimDailyChestRequested does NOT mark isDailyRewardAvailable false on transient network failure',
      build: () {
        when(() => mockClaimDailyChest(any())).thenAnswer(
          (_) async => Left(ServerFailure('network-unreachable')),
        );
        return bloc;
      },
      seed: () => const EconomyState(isDailyRewardAvailable: true),
      act: (bloc) => bloc.add(const EconomyClaimDailyChestRequested(25)),
      expect: () => [
        const EconomyState(isLoading: true, isDailyRewardAvailable: true),
        isA<EconomyState>()
            .having((s) => s.isLoading, 'isLoading', false)
            .having((s) => s.isDailyRewardAvailable, 'isDailyRewardAvailable', true)
            .having((s) => s.message, 'message', isNotNull),
      ],
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyCheckDailyRewardRequested emits isDailyRewardAvailable: false when user claimed today',
      build: () {
        when(() => mockAuthBloc.state).thenReturn(
          AuthState.authenticated(
            UserEntity(
              id: '1',
              email: 'test@vowl.com',
              lastDailyRewardDate: DateTime.now(),
            ),
          ),
        );
        return bloc;
      },
      act: (bloc) => bloc.add(const EconomyCheckDailyRewardRequested()),
      expect: () => [const EconomyState(isDailyRewardAvailable: false)],
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyConsumeHintRequested executes 0ms optimistic deduction on AuthBloc, calls useHint, and refreshes user',
      build: () {
        when(() => mockUseHint(any())).thenAnswer((_) async => const Right(null));
        return bloc;
      },
      act: (bloc) => bloc.add(const EconomyConsumeHintRequested()),
      expect: () => [
        const EconomyState(isLoading: true),
        const EconomyState(isLoading: false),
      ],
      verify: (_) {
        verify(() => mockAuthBloc.add(const AuthHintConsumedOptimistic())).called(1);
        verify(() => mockUseHint(any())).called(1);
        verify(() => mockAuthBloc.add(const AuthRefreshUser())).called(1);
      },
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyConsumeHintRequested rolls back AuthBloc state when useHint fails',
      build: () {
        when(() => mockUseHint(any())).thenAnswer(
          (_) async => Left(ServerFailure('network-error')),
        );
        return bloc;
      },
      act: (bloc) => bloc.add(const EconomyConsumeHintRequested()),
      expect: () => [
        const EconomyState(isLoading: true),
        isA<EconomyState>().having((s) => s.isLoading, 'isLoading', false),
      ],
      verify: (_) {
        verify(() => mockAuthBloc.add(const AuthHintConsumedOptimistic())).called(1);
        verify(() => mockUseHint(any())).called(1);
        verify(() => mockAuthBloc.add(const AuthHintRollback())).called(1);
      },
    );

    blocTest<EconomyBloc, EconomyState>(
      'EconomyClaimVipGiftRequested clears prior error message on retry so offline retries still emit transitions',
      build: () {
        when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => false);
        return bloc;
      },
      seed: () => const EconomyState(
        isLoading: false,
        message: 'auth.network_unreachable',
      ),
      act: (bloc) => bloc.add(const EconomyClaimVipGiftRequested()),
      expect: () => [
        const EconomyState(isLoading: true, message: null),
        isA<EconomyState>()
            .having((s) => s.isLoading, 'isLoading', false)
            .having((s) => s.message, 'message', isNotNull),
      ],
    );
  });
}

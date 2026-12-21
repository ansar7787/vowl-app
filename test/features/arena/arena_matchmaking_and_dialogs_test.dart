import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_deep_link_resolver_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_lobby_waiting_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_matchmaking_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_quit_match_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_refuel_dialog.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_result_dialog.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockArenaRepository extends Mock implements ArenaRepository {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockAdService extends Mock implements AdService {}

void main() {
  late _MockAuthBloc authBloc;
  late _MockArenaRepository arenaRepo;
  late _MockNetworkInfo networkInfo;

  const user = UserEntity(
    id: 'user_1',
    email: 'duelist@vowl.app',
    displayName: 'Nova Duelist',
    coins: 120,
    duelWins: 5,
    duelLosses: 2,
  );

  setUp(() async {
    authBloc = _MockAuthBloc();
    arenaRepo = _MockArenaRepository();
    networkInfo = _MockNetworkInfo();
    when(() => authBloc.state).thenReturn(AuthState.authenticated(user));
    when(() => networkInfo.hasRealConnection).thenAnswer((_) async => true);
    when(() => networkInfo.isConnected).thenAnswer((_) async => true);

    await di.sl.reset();
    di.sl.registerLazySingleton<ArenaRepository>(() => arenaRepo);
    di.sl.registerLazySingleton<NetworkInfo>(() => networkInfo);
    di.sl.registerLazySingleton<AdService>(() => _MockAdService());
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget wrapApp(
    Widget child, {
    ThemeData? theme,
    Size screenSize = const Size(390, 844),
  }) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: MediaQuery(
            data: MediaQueryData(size: screenSize),
            child: child,
          ),
        ),
      ),
    );
  }

  group('ArenaMatchmakingScreen & ArenaLobbyWaitingScreen', () {
    testWidgets('ArenaMatchmakingScreen renders search state and refunds on cancel', (tester) async {
      final pendingMatch = Completer<ArenaDuelSession>();
      when(() => arenaRepo.quickMatch(currentUser: user))
          .thenAnswer((_) => pendingMatch.future);
      when(() => arenaRepo.cancelMatchmaking(userId: 'user_1'))
          .thenAnswer((_) async {});
      when(() => arenaRepo.refundStake(userId: 'user_1'))
          .thenAnswer((_) async {});

      await tester.pumpWidget(
        wrapApp(const ArenaMatchmakingScreen(user: user)),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Entry 30 · Win 50 + 5 XP'), findsOneWidget);
      expect(find.text('Cancel Matchmaking'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cancel Matchmaking'));
      await tester.pump(const Duration(milliseconds: 50));

      verify(() => arenaRepo.cancelMatchmaking(userId: 'user_1')).called(1);
      verify(() => arenaRepo.refundStake(userId: 'user_1')).called(1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('ArenaLobbyWaitingScreen renders host vs waiting rival, room code, and quit guard', (tester) async {
      when(() => arenaRepo.listenToRoom('VOWL42'))
          .thenAnswer((_) => const Stream.empty());
      when(() => arenaRepo.forfeitMatch(roomCode: 'VOWL42', userId: 'user_1'))
          .thenAnswer((_) async {});

      final session = ArenaDuelSession(
        roomCode: 'VOWL42',
        hostId: 'user_1',
        hostName: 'Nova Duelist',
        status: 'waiting',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        wrapApp(ArenaLobbyWaitingScreen(session: session), theme: AppTheme.darkTheme),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Private Duel Lobby'), findsOneWidget);
      expect(find.text('ROOM CODE'), findsOneWidget);
      expect(find.text('VOWL42'), findsOneWidget);
      expect(find.text('Copy Code'), findsOneWidget);
      expect(find.text('Share Card'), findsOneWidget);
      expect(find.text('Close Room & Refund (30 coins)'), findsOneWidget);

      await tester.tap(find.text('Close Room & Refund (30 coins)'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Leave Room?'), findsOneWidget);
      expect(find.text('Keep Waiting'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Keep Waiting'));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('ArenaDeepLinkResolverScreen recovery states', () {
    testWidgets('shows auth required card when signed out', (tester) async {
      when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());

      await tester.pumpWidget(
        wrapApp(const ArenaDeepLinkResolverScreen(roomCode: 'vowl99')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Match Unavailable'), findsOneWidget);
      expect(find.text('Room code: VOWL99'), findsOneWidget);
      expect(find.text('Sign In to Join Duel'), findsOneWidget);
      expect(find.text('Go Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows offline retry card and low-coin refuel card cleanly', (tester) async {
      when(() => networkInfo.hasRealConnection).thenAnswer((_) async => false);

      await tester.pumpWidget(
        wrapApp(const ArenaDeepLinkResolverScreen(roomCode: 'room01')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Match Unavailable'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      when(() => networkInfo.hasRealConnection).thenAnswer((_) async => true);
      const brokeUser = UserEntity(
        id: 'user_broke',
        email: 'b@vowl.app',
        displayName: 'Broke',
        coins: 10,
      );
      when(() => authBloc.state).thenReturn(AuthState.authenticated(brokeUser));

      await tester.pumpWidget(
        wrapApp(const ArenaDeepLinkResolverScreen(key: ValueKey('room02'), roomCode: 'room02')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not Enough Coins'), findsOneWidget);
      expect(find.text('10 coins'), findsOneWidget);
      expect(find.text('30 coins'), findsOneWidget);
      expect(find.text('Watch Ad (+30 coins)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ArenaQuitMatchDialog & ArenaRefuelDialog', () {
    testWidgets('ArenaQuitMatchDialog renders active forfeit and waiting modes', (tester) async {
      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: ArenaQuitMatchDialog(onStay: () {}, onForfeit: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Forfeit Match?'), findsOneWidget);
      expect(find.text('Keep Playing'), findsOneWidget);
      expect(find.text('Forfeit (30 coins)'), findsOneWidget);

      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: ArenaQuitMatchDialog(
              isWaitingLobby: true,
              onStay: () {},
              onForfeit: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Leave Room?'), findsOneWidget);
      expect(find.text('Keep Waiting'), findsOneWidget);
      expect(find.text('Leave Room'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ArenaRefuelDialog adapts CTA cleanly for free vs VIP on 320dp', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: ArenaRefuelDialog(
              currentCoins: 15,
              isPremium: false,
              onWatchAd: () {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not Enough Coins'), findsOneWidget);
      expect(find.text('15 coins'), findsOneWidget);
      expect(find.text('Watch Video Ad'), findsOneWidget);
      expect(find.text('Remove Ads with VIP'), findsOneWidget);

      await tester.pumpWidget(
        wrapApp(
          Scaffold(
            body: ArenaRefuelDialog(
              currentCoins: 15,
              isPremium: true,
              onWatchAd: () {},
              onCancel: () {},
            ),
          ),
          theme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Instant Coin Refill'), findsOneWidget);
      expect(find.text('Remove Ads with VIP'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('ArenaResultDialog Clean-Slate layout & interactions', () {
    testWidgets('renders cleanly across 320x568, 390x844, 430x932 with ad bonus claim', (tester) async {
      for (final size in const [Size(320, 568), Size(390, 844), Size(430, 932)]) {
        tester.view.physicalSize = Size(size.width * 2, size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapApp(
            screenSize: size,
            ArenaResultDialog(
              key: ValueKey(size),
              isWinner: true,
              isSpeedTieBreak: true,
              speedDiffSeconds: 2.45,
              myScore: 450,
              rivalScore: 450,
              myCorrectCount: 5,
              rivalCorrectCount: 5,
              myTotalTimeMs: 7200,
              rivalTotalTimeMs: 9650,
              myName: 'Lexicon Master',
              rivalName: 'Sophia Chen',
              payoutCoins: 50,
              roomCode: 'VOWL-DUEL-999',
              showConfetti: false,
              roundResults: const [
                ArenaRoundResult(
                  mechanic: ArenaMechanicType.wordSnap,
                  isCorrect: true,
                  myTimeMs: 1100,
                  myPoints: 90,
                  prompt: 'Antonym of Scarce?',
                  correctAnswer: 'Abundant',
                ),
              ],
              onWatchBonusAd: () async => 50,
              onRematch: () {},
              onClose: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Speed Victory'), findsOneWidget);
        expect(find.text('Double Coins'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (size.width == 390) {
          final myNameRender = tester.renderObject<RenderParagraph>(
            find.text('Lexicon Master'),
          );
          expect(myNameRender.didExceedMaxLines, isFalse);

          await tester.tap(find.text('Double Coins'));
          await tester.pumpAndSettle();
          expect(find.text('Bonus Claimed (+50 coins)'), findsOneWidget);
        }
      }
    });
  });
}

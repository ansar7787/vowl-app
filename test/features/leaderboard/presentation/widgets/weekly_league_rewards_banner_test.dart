import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_rewards_banner.dart';

class MockLocaleService extends Mock implements LocaleService {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocaleService mockLocaleService;
  late MockSoundService mockSoundService;

  final unclaimedUser = UserEntity(
    id: 'user_winner_1',
    email: 'winner@vowl.app',
    displayName: 'Winner One',
    totalExp: 18000,
    previousRank: 1,
    claimedWeeklyRewardWeekKeys: const [],
  );

  setUp(() {
    mockLocaleService = MockLocaleService();
    mockSoundService = MockSoundService();

    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    di.sl.registerSingleton<LocaleService>(mockLocaleService);

    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
    di.sl.registerSingleton<SoundService>(mockSoundService);

    when(
      () => mockLocaleService.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      if (fallback != null) {
        final args = inv.namedArguments[#args] as List<String>? ?? [];
        var result = fallback;
        for (var i = 0; i < args.length; i++) {
          result = result.replaceAll('{$i}', args[i]);
        }
        return result;
      }
      return inv.positionalArguments[0] as String;
    });

    when(() => mockSoundService.playLevelComplete()).thenAnswer((_) async {});
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
  });

  Widget buildTestWidget(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, _) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('calculates ISO-8601 week key deterministically', (tester) async {
    // 2026-11-04 is a Wednesday in ISO week 45 of 2026
    final date = DateTime.utc(2026, 11, 4);
    final weekKey = WeeklyLeagueRewardsBanner.getCurrentWeekKey(date);
    expect(weekKey, equals('2026-W45'));

    // Previous week is week 44
    final prevWeek = WeeklyLeagueRewardsBanner.getPreviousWeekKey(date);
    expect(prevWeek, equals('2026-W44'));
  });

  testWidgets(
    'renders premier prize badges and unclaimed prize alert when user won top rank',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestWidget(WeeklyLeagueRewardsBanner(currentUser: unclaimedUser)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rewards & Winners'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('1st'), findsOneWidget);
      expect(find.text('7d VIP'), findsOneWidget);
      expect(find.text('+500'), findsOneWidget); // 1st prize column
      expect(find.text('500'), findsOneWidget); // winner banner coin value
      expect(find.text('2nd'), findsOneWidget);
      expect(find.text('3d VIP'), findsOneWidget);
      expect(find.text('+300'), findsOneWidget);
      expect(find.text('3rd'), findsOneWidget);
      expect(find.text('1d VIP'), findsOneWidget);
      expect(find.text('+200'), findsOneWidget);
      expect(find.text('4-10th'), findsOneWidget);
      expect(find.text('Top 10'), findsOneWidget);
      expect(find.text('+100'), findsOneWidget);
      expect(find.byType(VowlCoinIcon), findsWidgets);

      // Unclaimed banner shows rank + compact placement/prizes with clear gap before Claim
      expect(find.text('Rank #1 Last Week!'), findsOneWidget);
      expect(find.text('Weekly League Champion'), findsNothing);
      final subtitleFinder = find.text('1st Place · 7d VIP · ');
      expect(subtitleFinder, findsOneWidget);
      final claimFinder = find.text('Claim');
      expect(claimFinder, findsOneWidget);
      expect(
        tester.getTopLeft(claimFinder).dx -
            tester.getTopRight(find.text('500')).dx,
        greaterThan(8.0),
      );
    },
  );

  testWidgets(
    'renders claimed status with exact numbers when user already claimed weekly prize',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final claimedUser = UserEntity(
        id: 'user_winner_1',
        email: 'winner@vowl.app',
        displayName: 'Winner One',
        totalExp: 18000,
        previousRank: 1,
        previousRankWeekKey: WeeklyLeagueRewardsBanner.getPreviousWeekKey(),
        claimedWeeklyRewardWeekKeys: [
          WeeklyLeagueRewardsBanner.getPreviousWeekKey(),
        ],
      );

      await tester.pumpWidget(
        buildTestWidget(WeeklyLeagueRewardsBanner(currentUser: claimedUser)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rank #1 Last Week!'), findsOneWidget);
      expect(find.text('Claimed'), findsOneWidget);
      expect(find.text('Awarded · 7d VIP · '), findsOneWidget);
      expect(find.text('+500'), findsOneWidget);
      expect(find.text('500'), findsOneWidget);
      expect(find.text('Claim'), findsNothing);
    },
  );

  testWidgets(
    'keeps Claim button active when onClaimReward fails instead of falsely showing Claimed',
    (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      var attempts = 0;
      await tester.pumpWidget(
        buildTestWidget(
          WeeklyLeagueRewardsBanner(
            currentUser: unclaimedUser,
            onClaimReward: (rank, vipDays, coins, weekKey) async {
              attempts++;
              throw StateError('network_offline');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final claimFinder = find.text('Claim');
      expect(claimFinder, findsOneWidget);
      await tester.tap(claimFinder);
      await tester.pumpAndSettle();

      expect(attempts, 1);
      expect(find.text('Claim'), findsOneWidget);
      expect(find.text('Claimed'), findsNothing);
    },
  );
}

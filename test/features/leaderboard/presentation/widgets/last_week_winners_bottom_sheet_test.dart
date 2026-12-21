import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_bottom_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_unclaimed_banner.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/league_prize_tiers_view.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_champion_dialog.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;
  final prevWeek = WeeklyLeagueRewardHelper.getPreviousWeekKey();

  setUp(() {
    mockAuthBloc = MockAuthBloc();
  });

  testWidgets('unified sheet switches between Last Week Winners & Prize Tiers and claims reward', (
    tester,
  ) async {
    final monday = WeeklyLeagueRewardHelper.getMondayForWeekKey(prevWeek);
    final dayKey =
        '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

    final user = UserEntity(
      id: 'w1',
      email: 'w@vowl.app',
      displayName: 'Maya',
      dailyXpHistory: {dayKey: 420},
      previousRank: 1,
      previousRankWeekKey: prevWeek,
    );
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    var claimed = false;
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: LastWeekWinnersBottomSheet(
              winners: const [],
              allUsers: [user],
              currentUser: user,
              weekKey: prevWeek,
              onClaimReward: (rank, vipDays, coins, wk) async {
                claimed = rank == 1 && vipDays == 7 && coins == 500;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('#1 WEEKLY PRIZE'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(WeeklyLeagueRewardBanner),
        matching: find.text('500'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(WeeklyLeagueRewardBanner),
        matching: find.text('7d VIP'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Claim'));
    await tester.pump();
    expect(claimed, isTrue);
    expect(find.text('#1 PRIZE CLAIMED'), findsOneWidget);
    expect(find.text('Claimed'), findsOneWidget);

    await tester.tap(find.text('Prize Tiers'));
    await tester.pump();
    expect(find.byType(LeaguePrizeTiersView), findsOneWidget);
    expect(find.text('Weekly League Champion'), findsOneWidget);
    expect(find.text('#1 PRIZE CLAIMED'), findsOneWidget);

    await tester.tap(find.text('Claimed'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(WeeklyLeagueChampionDialog), findsOneWidget);
    expect(find.text('REWARD CLAIMED'), findsOneWidget);
    await tester.tap(find.text('GOT IT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(WeeklyLeagueChampionDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

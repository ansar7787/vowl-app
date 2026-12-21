import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_bottom_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/league_prize_tiers_view.dart';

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
    await tester.tap(find.text('Claim #1 Prize · 7d VIP & 500 Coins'));
    await tester.pump();
    expect(claimed, isTrue);

    await tester.tap(find.text('Prize Tiers'));
    await tester.pump();
    expect(find.byType(LeaguePrizeTiersView), findsOneWidget);
    expect(find.text('Weekly League Champion'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

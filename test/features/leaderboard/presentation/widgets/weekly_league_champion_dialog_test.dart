import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_champion_dialog.dart';

void main() {
  testWidgets('WeeklyLeagueChampionDialog renders Clean Swiss Bento celebration safely', (
    tester,
  ) async {
    VowlMotion.lowAnimationModeOverride.value = true;
    addTearDown(() => VowlMotion.lowAnimationModeOverride.value = false);

    const user = UserEntity(
      id: 'u1',
      email: 'champ@vowl.app',
      displayName: 'Alex',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: WeeklyLeagueChampionDialog(
            user: user,
            rank: 1,
            vipDays: 7,
            coins: 500,
            weekKey: '2026-W50',
            isAlreadyClaimed: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('REWARD CLAIMED'), findsOneWidget);
    expect(find.text('Weekly League Champion'), findsOneWidget);
    expect(find.text('7d VIP'), findsOneWidget);
    expect(find.text('+500 Coins'), findsOneWidget);
    expect(find.text('GOT IT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

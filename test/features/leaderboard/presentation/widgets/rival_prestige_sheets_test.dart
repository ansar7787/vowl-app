import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/prestige_trophy_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/rival_challenge_sheet.dart';

void main() {
  const me = UserEntity(
    id: 'me',
    email: 'me@vowl.app',
    displayName: 'Sam',
    cachedWeeklyExp: 200,
    currentStreak: 5,
    totalExp: 400,
  );
  const rival = UserEntity(
    id: 'r1',
    email: 'r@vowl.app',
    displayName: 'Jordan',
    cachedWeeklyExp: 250,
  );

  testWidgets('RivalChallengeSheet displays XP gap and triggers Arena callback', (
    tester,
  ) async {
    var duelled = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => RivalChallengeSheet.show(
                context: context,
                rival: rival,
                rivalRank: 4,
                currentUser: me,
                currentUserRank: 5,
                onStartDuel: () => duelled = true,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('+51 XP needed to pass #4'), findsOneWidget);
    await tester.tap(find.text('Challenge in 1v1 Arena'));
    await tester.pumpAndSettle();
    expect(duelled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PrestigeTrophySheet shows rank, XP and share action', (
    tester,
  ) async {
    var shared = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.midnightTheme,
        home: Scaffold(
          body: PrestigeTrophySheet(
            user: me,
            rank: 2,
            onShareRank: () => shared = true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    await tester.tap(find.text('Share Rank'));
    expect(shared, isTrue);
    expect(tester.takeException(), isNull);
  });
}

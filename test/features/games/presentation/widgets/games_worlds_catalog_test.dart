import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/widgets/games_catalog_tile.dart';
import 'package:vowl/features/games/presentation/widgets/games_worlds_grid.dart';

void main() {
  const user = UserEntity(
    id: 'u1',
    email: 'u@vowl.app',
    completedLevels: {'flashcards': [1, 2]},
    starRatings: {'flashcards': {'1': 3, '2': 2}},
  );

  testWidgets('GamesWorldsGrid renders all 9 skill worlds cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: GamesWorldsGrid(
              user: user,
              onHaptic: () {},
              onSwitchToCatalog: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('Grammar'), findsOneWidget);
    expect(find.text('Elite Mastery'), findsOneWidget);
    expect(find.text('Worlds'), findsOneWidget);
    expect(find.text('All 100'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GamesCatalogTile displays real progress and stars cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.midnightTheme,
        home: Scaffold(
          body: GamesCatalogTile(
            subtype: GameSubtype.flashcards,
            user: user,
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Lv.3'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

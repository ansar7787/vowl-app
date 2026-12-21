import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/pages/quest_sequence_page.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;

  const user = UserEntity(id: 'u_seq_1', email: 'seq@vowl.app');
  final quests = [
    const GameQuest(
      id: 'q1',
      type: QuestType.vocabulary,
      subtype: GameSubtype.flashcards,
      instruction: 'Round 1',
      difficulty: 1,
    ),
    const GameQuest(
      id: 'q2',
      type: QuestType.grammar,
      subtype: GameSubtype.grammarQuest,
      instruction: 'Round 2',
      difficulty: 1,
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockAuthBloc = MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  testWidgets('QuestSequencePage renders Clean Swiss Bento briefing rail', (
    tester,
  ) async {
    final pushed = <String>[];
    final router = GoRouter(
      initialLocation: '/quest-sequence',
      routes: [
        GoRoute(
          path: '/quest-sequence',
          builder: (_, _) => QuestSequencePage(
            sequenceId: 'rapid_recall',
            quests: quests,
          ),
        ),
        GoRoute(
          path: '/game',
          builder: (_, state) {
            pushed.add(state.uri.toString());
            return const Scaffold(body: Text('mini_game'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(MeshGradientBackground), findsNothing);
    expect(find.byType(GlassTile), findsNothing);
    expect(find.text('Rapid Recall'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);
    expect(find.text('Start Round 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuestSequencePage renders empty state when quests is empty', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/quest-sequence',
      routes: [
        GoRoute(
          path: '/quest-sequence',
          builder: (_, _) => const QuestSequencePage(
            sequenceId: 'rapid_recall',
            quests: <GameQuest>[],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('QUEST COMPLETED!'), findsNothing);
    expect(find.text('No rounds available right now.'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

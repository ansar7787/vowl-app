import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/toll_gate_bottom_sheet.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;

  const freeUser = UserEntity(
    id: 'u_toll_1',
    email: 'toll@vowl.app',
    keys: 2,
    isPremium: false,
  );

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(freeUser));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  testWidgets('TollGateBottomSheet opens cleanly with key CTA & VIP upsell', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => TollGateBottomSheet.show(
                  context: context,
                  level: 4,
                  gameType: 'flashcards',
                ),
                child: const Text('Open Toll'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Toll'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock Next 3 Levels'), findsOneWidget);
    expect(find.text('Use 1 Golden Key (2 left)'), findsOneWidget);
    expect(find.text('Go VIP · Unlock All Levels'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

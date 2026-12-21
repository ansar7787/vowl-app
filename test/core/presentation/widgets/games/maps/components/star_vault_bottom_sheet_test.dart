import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/star_vault_bottom_sheet.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;

  const user = UserEntity(
    id: 'u_vault_1',
    email: 'vault@vowl.app',
    starRatings: {
      'flashcards': {'1': 3, '2': 3, '3': 3, '4': 3, '5': 3},
    },
  );

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  test('chestRequirementAt scales accurately', () {
    expect(StarVaultBottomSheet.chestRequirementAt(0), 15);
    expect(StarVaultBottomSheet.chestRequirementAt(9), 150);
    expect(StarVaultBottomSheet.chestRequirementAt(10), 180);
  });

  testWidgets('StarVaultBottomSheet renders claimable tier cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: StarVaultBottomSheet(
              gameType: 'flashcards',
              primaryColor: Colors.purple,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Star Vault'), findsOneWidget);
    expect(find.text('Claim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/bento_map_header.dart';
import 'package:vowl/core/presentation/widgets/games/maps/modern_category_map.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockLocaleService mockLocaleService;

  const user = UserEntity(
    id: 'u_map_1',
    email: 'map@vowl.app',
    completedLevels: {'flashcards': [1, 2]},
    unlockedLevels: {'flashcards': 5},
    starRatings: {'flashcards': {'1': 3, '2': 2}},
  );

  setUpAll(() {
    mockLocaleService = MockLocaleService();
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer(
      (inv) =>
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String,
    );
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    di.sl.registerSingleton<LocaleService>(mockLocaleService);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  tearDown(() async {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    List<String>? pushed,
  }) {
    final router = GoRouter(
      initialLocation: '/levels',
      routes: [
        GoRoute(
          path: '/levels',
          builder: (_, _) => const ModernCategoryMap(
            categoryId: 'vocabulary',
            gameType: 'flashcards',
          ),
        ),
        for (final path in ['/learn', '/practice', '/game'])
          GoRoute(
            path: path,
            builder: (_, state) {
              pushed?.add(state.uri.toString());
              return Scaffold(body: Text('route:$path'));
            },
          ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: textDirection,
        child: BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp.router(theme: theme, routerConfig: router),
        ),
      ),
    );
  }

  testWidgets('renders Clean Swiss Bento level chapters with zero mesh/blur', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();

    expect(find.byType(MeshGradientBackground), findsNothing);
    expect(find.byType(BentoMapHeader), findsOneWidget);
    expect(find.text('Star Vault'), findsOneWidget);
    expect(find.text('Play Level 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('launches playable level & survives 320x568@2.0x RTL and Dark/Midnight', (
    tester,
  ) async {
    final pushed = <String>[];
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.darkTheme, pushed: pushed),
    );
    await tester.pump();
    await tester.tap(find.text('Play Level 3'));
    await tester.pumpAndSettle();
    expect(pushed.isNotEmpty, isTrue);

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildHarness(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

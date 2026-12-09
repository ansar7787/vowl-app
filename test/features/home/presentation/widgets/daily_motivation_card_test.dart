import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/opponent_buddy.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_buddy_badge.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/widgets/daily_motivation_card.dart';

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class TestAssetBundle extends CachingAssetBundle {
  final String title;
  final String text;

  TestAssetBundle({
    this.title = 'Date Formats',
    this.text =
        "A day name and a date are different things: 'Monday' is the weekday.",
  });

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == 'assets/curriculum/calendar/vowl_calendar.json') {
      final now = DateTime.now();
      final mm = now.month.toString().padLeft(2, '0');
      final dd = now.day.toString().padLeft(2, '0');
      return jsonEncode({
        'annual': {
          '$mm-$dd': {
            'title': title,
            'text': text,
          },
        },
      });
    }
    if (key.endsWith('.svg')) {
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1 1"></svg>';
    }
    return '';
  }

  @override
  Future<ByteData> load(String key) async {
    final str = await loadString(key);
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(str)));
  }
}

class DelayedAssetBundle extends CachingAssetBundle {
  final Completer<String> completer;

  DelayedAssetBundle(this.completer);

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    if (key.endsWith('.svg')) {
      return Future.value(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1 1"></svg>',
      );
    }
    return completer.future;
  }

  @override
  Future<ByteData> load(String key) async {
    final str = await loadString(key);
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(str)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHapticService;
  late MockLocaleService mockLocaleService;
  late List<String> navigatedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockHapticService = MockHapticService();
    mockLocaleService = MockLocaleService();
    navigatedRoutes = [];

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      var res =
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String;
      final args = inv.namedArguments[#args] as List<String>?;
      if (args != null && args.isNotEmpty) {
        for (int i = 0; i < args.length; i++) {
          res = res.replaceAll('{$i}', args[i]);
        }
        for (final arg in args) {
          res = res.replaceFirst('{}', arg);
        }
      }
      return res;
    });

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerSingleton<HapticService>(mockHapticService);

    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    initLocaleServiceReference(mockLocaleService);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
  });

  Widget createTestWidget({
    ThemeMode themeMode = ThemeMode.dark,
    bool useMidnight = false,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    String title = 'Date Formats',
    String text =
        "A day name and a date are different things: 'Monday' is the weekday.",
    AssetBundle? customBundle,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Directionality(
            textDirection: textDirection,
            child: const Scaffold(
              body: SingleChildScrollView(
                child: DailyMotivationCard(),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.libraryRoute,
          builder: (context, state) {
            navigatedRoutes.add(AppRouter.libraryRoute);
            return const Scaffold(body: Text('LibraryScreen'));
          },
        ),
        GoRoute(
          path: AppRouter.categoryGamesRoute,
          builder: (context, state) {
            final cat = state.uri.queryParameters['category'] ?? '';
            navigatedRoutes.add('${AppRouter.categoryGamesRoute}?category=$cat');
            return Scaffold(body: Text('CategoryGames: $cat'));
          },
        ),
        GoRoute(
          path: AppRouter.vowlMascotRoute,
          builder: (context, state) {
            navigatedRoutes.add(AppRouter.vowlMascotRoute);
            return const Scaffold(body: Text('MascotScreen'));
          },
        ),
      ],
    );

    return DefaultAssetBundle(
      bundle: customBundle ?? TestAssetBundle(title: title, text: text),
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, height),
          textScaler: TextScaler.linear(textScale),
        ),
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp.router(
            themeMode: useMidnight ? ThemeMode.dark : themeMode,
            theme: AppTheme.lightTheme,
            darkTheme: useMidnight
                ? AppTheme.midnightTheme
                : AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  group('DailyMotivationCard Editorial Rendering Tests', () {
    testWidgets('renders date, topic pill, unquoted note body, and localized CTA', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(DailyMotivationCard), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
      expect(find.byType(OpponentBuddy), findsOneWidget);
      expect(find.byType(VowlBuddyBadge), findsNothing);
      expect(find.text('Date Formats'), findsOneWidget);
      expect(find.text('Practice Grammar'), findsOneWidget);
      expect(find.text('Hoot of Wisdom'), findsOneWidget);
    });

    testWidgets('tapping Revo badge never navigates to user buddy screen', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(OpponentBuddy));
      await tester.pumpAndSettle();

      expect(navigatedRoutes, isNot(contains(AppRouter.vowlMascotRoute)));
    });

    testWidgets('note text is start-aligned without artificial quote wrapping', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      final noteFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data ?? '').contains('day name and a date'),
      );
      expect(noteFinder, findsOneWidget);
      final noteWidget = tester.widget<Text>(noteFinder);
      expect(noteWidget.data, startsWith('A day name'));
      expect(noteWidget.textAlign, equals(TextAlign.start));
      expect(noteWidget.softWrap, isTrue);
    });
  });

  group('DailyMotivationCard Topic Resolution & Navigation', () {
    test('maps every vowl_calendar theme cleanly to real QuestType categories', () {
      expect(
        DailyMotivationCard.resolveTargetCategory('Date Formats'),
        QuestType.grammar,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Dates and Days'),
        QuestType.grammar,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Day or Month First?'),
        QuestType.grammar,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Counting Days'),
        QuestType.reading,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Counting Thursdays'),
        QuestType.reading,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Deadlines'),
        QuestType.reading,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Appointments'),
        QuestType.roleplay,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('Date Conflicts'),
        QuestType.roleplay,
      );
      expect(
        DailyMotivationCard.resolveTargetCategory('School and Work'),
        QuestType.roleplay,
      );
    });

    testWidgets('tapping CTA navigates to resolved categoryGamesRoute', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget(title: 'Appointments'));
      await tester.pumpAndSettle();

      expect(find.text('Practice Roleplay'), findsOneWidget);
      await tester.tap(find.text('Practice Roleplay'));
      await tester.pumpAndSettle();

      expect(
        navigatedRoutes,
        contains('${AppRouter.categoryGamesRoute}?category=roleplay'),
      );
      verify(() => mockHapticService.selection()).called(1);
    });

    testWidgets('tapping card body also navigates to resolved categoryGamesRoute', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget(title: 'Counting Days'));
      await tester.pumpAndSettle();

      final noteFinder = find.textContaining('day name and a date');
      await tester.tap(noteFinder);
      await tester.pumpAndSettle();

      expect(
        navigatedRoutes,
        contains('${AppRouter.categoryGamesRoute}?category=reading'),
      );
      verify(() => mockHapticService.selection()).called(1);
    });
  });

  group('DailyMotivationCard Responsiveness, RTL & Themes', () {
    testWidgets(
      'renders cleanly on 320dp mobile screen with long topic and 1.3x text zoom',
      (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            width: 320,
            height: 568,
            textScale: 1.3,
            title: 'Where October Ends',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DailyMotivationCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders cleanly in Light, Midnight, and RTL modes', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget(themeMode: ThemeMode.light));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(createTestWidget(useMidnight: true));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        createTestWidget(textDirection: TextDirection.rtl),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders full-card skeleton while loading without flashing fallback text',
      (tester) async {
        final completer = Completer<String>();
        await tester.pumpWidget(
          createTestWidget(customBundle: DelayedAssetBundle(completer)),
        );
        await tester.pump();

        expect(find.byType(ShimmerLoading), findsWidgets);
        expect(find.text('Calendar Tip'), findsNothing);
        expect(find.text('Practice Reading'), findsNothing);
        expect(find.text('Hoot of Wisdom'), findsNothing);

        final now = DateTime.now();
        final mm = now.month.toString().padLeft(2, '0');
        final dd = now.day.toString().padLeft(2, '0');
        completer.complete(
          jsonEncode({
            'annual': {
              '$mm-$dd': {
                'title': 'Date Formats',
                'text': 'Write the month name clearly.',
              },
            },
          }),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ShimmerLoading), findsNothing);
        expect(find.text('Date Formats'), findsOneWidget);
        expect(find.text('Practice Grammar'), findsOneWidget);
      },
    );
  });
}

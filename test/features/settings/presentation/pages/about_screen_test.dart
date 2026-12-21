import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/review_service.dart';
import 'package:vowl/features/settings/presentation/pages/about_screen.dart';

class _MockReviewService extends Mock implements ReviewService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockReviewService reviewService;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/package_info'), (call) async {
      return {'appName': 'Vowl', 'packageName': 'com.vowl.app', 'version': '2.4.0', 'buildNumber': '24'};
    });

    reviewService = _MockReviewService();
    when(() => reviewService.openStoreListing()).thenAnswer((_) async => true);

    await di.sl.reset();
    di.sl.registerSingleton<ReviewService>(reviewService);
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async => di.sl.reset());

  Widget buildApp({Size size = const Size(390, 844), ThemeData? theme}) {
    final router = GoRouter(
      initialLocation: '/about',
      routes: [
        GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
        GoRoute(path: AppRouter.settingsRoute, builder: (_, _) => const Scaffold(body: Text('SETTINGS_PAGE'))),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp.router(theme: theme ?? AppTheme.lightTheme, routerConfig: router),
    );
  }

  group('AboutScreen', () {
    testWidgets('renders Clean-White Swiss Bento hero, info, and legal groups cleanly', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(find.text('Vowl'), findsOneWidget);
      expect(find.text('v2.4.0'), findsOneWidget);
      expect(find.text('APP INFO'), findsOneWidget);
      expect(find.text('Developer'), findsOneWidget);
      expect(find.text('Vowl Team'), findsOneWidget);
      expect(find.text('Rate Vowl'), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);
      expect(find.text('LEGAL & OPEN SOURCE'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Open-Source Licenses'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping Rate Vowl calls ReviewService and Licenses opens LicensePage', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rate Vowl'));
      await tester.pumpAndSettle();
      verify(() => reviewService.openStoreListing()).called(1);

      await tester.ensureVisible(find.text('Open-Source Licenses'));
      await tester.tap(find.text('Open-Source Licenses'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly across compact, tablet, and Midnight theme with zero overflow', (tester) async {
      for (final spec in [
        (size: const Size(360, 640), theme: AppTheme.lightTheme),
        (size: const Size(800, 1280), theme: AppTheme.darkTheme),
        (size: const Size(390, 844), theme: AppTheme.midnightTheme),
      ]) {
        tester.view.physicalSize = Size(spec.size.width * 2, spec.size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(buildApp(size: spec.size, theme: spec.theme));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}

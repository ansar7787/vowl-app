import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_learn_screen.dart';

class _MockTtsService extends Mock implements TtsService {}

class _MockHapticService extends Mock implements HapticService {}

class _DelayedAssetBundle extends CachingAssetBundle {
  final String payload;
  final Duration delay;

  _DelayedAssetBundle({required this.payload, this.delay = Duration.zero});

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return payload;
  }

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(payload)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTtsService mockTts;
  late _MockHapticService mockHaptic;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    await di.sl.reset();
    mockTts = _MockTtsService();
    mockHaptic = _MockHapticService();
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget wrapScreen(Widget child, {AssetBundle? bundle}) {
    final app = ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, _) =>
          MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
    return bundle != null
        ? DefaultAssetBundle(bundle: bundle, child: app)
        : app;
  }

  group('AntonymSearchLearnScreen', () {
    testWidgets(
      'shows GameShimmerLoading (never CircularProgressIndicator) and renders Split-Curtain Card',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(
          payload: raw,
          delay: const Duration(milliseconds: 80),
        );

        await tester.pumpWidget(
          wrapScreen(const AntonymSearchLearnScreen(level: 1), bundle: bundle),
        );
        await tester.pump();

        expect(find.byType(GameShimmerLoading), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        expect(find.text('Split Reality (1/3)'), findsOneWidget);
        expect(find.text('GENEROUS'), findsOneWidget);
        expect(find.text('STINGY'), findsOneWidget);
        expect(find.text("Don't confuse with: Frugal"), findsOneWidget);
        expect(find.textContaining('A2 Tip:'), findsOneWidget);
      },
    );

    testWidgets(
      'pole switch, confusable drawer, and next/previous navigation work',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(payload: raw);

        await tester.pumpWidget(
          wrapScreen(const AntonymSearchLearnScreen(level: 1), bundle: bundle),
        );
        await tester.pumpAndSettle();

        // Switch to opposite pole via accessible button
        await tester.tap(find.text('STINGY'));
        await tester.pumpAndSettle();
        expect(find.text('OPPOSITE REALITY'), findsWidgets);

        // Expand confusable trap drawer
        await tester.ensureVisible(find.text("Don't confuse with: Frugal"));
        await tester.tap(find.text("Don't confuse with: Frugal"));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('smart with money (positive)'),
          findsOneWidget,
        );

        // Advance to pair 2 and step back via onPrevious
        await tester.tap(find.text('Next Opposite Pair'));
        await tester.pumpAndSettle();
        expect(find.text('Split Reality (2/3)'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Split Reality (1/3)'), findsOneWidget);
      },
    );

    testWidgets('completing all pairs navigates to Practice route', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/learn',
        routes: [
          GoRoute(
            path: '/learn',
            builder: (context, _) => const AntonymSearchLearnScreen(level: 1),
          ),
          GoRoute(
            path: '/practice',
            builder: (context, _) =>
                const Scaffold(body: Text('PRACTICE_DESTINATION')),
          ),
        ],
      );

      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
      ).readAsStringSync();
      final bundle = _DelayedAssetBundle(payload: raw);

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: bundle,
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (context, _) => MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Next Opposite Pair'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next Opposite Pair'));
      await tester.pumpAndSettle();
      expect(find.text('Start Practice'), findsOneWidget);

      await tester.tap(find.text('Start Practice'));
      await tester.pumpAndSettle();
      expect(find.text('PRACTICE_DESTINATION'), findsOneWidget);
    });
  });
}

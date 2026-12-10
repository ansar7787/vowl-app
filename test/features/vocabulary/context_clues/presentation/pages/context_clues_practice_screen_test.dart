import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_practice_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clash_fixer_card.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_board.dart';

class _MockTtsService extends Mock implements TtsService {}

class _MockHapticService extends Mock implements HapticService {}

class _DelayedAssetBundle extends CachingAssetBundle {
  final String payload;
  final Duration delay;
  bool shouldFail;

  _DelayedAssetBundle({
    required this.payload,
    this.delay = Duration.zero,
    this.shouldFail = false,
  });

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (shouldFail) {
      throw StateError('Simulated asset failure');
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
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    mockTts = _MockTtsService();
    mockHaptic = _MockHapticService();
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});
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

  group('ContextCluesPracticeScreen', () {
    testWidgets(
      'shows GameShimmerLoading while loading and blocks scaffold CTA until solved',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(
          payload: raw,
          delay: const Duration(milliseconds: 60),
        );

        await tester.pumpWidget(
          wrapScreen(
            const ContextCluesPracticeScreen(level: 1),
            bundle: bundle,
          ),
        );

        expect(find.byType(GameShimmerLoading), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pumpAndSettle();

        expect(find.byType(PracticeClueWireBoard), findsOneWidget);
        verify(() => mockTts.preWarm()).called(greaterThanOrEqualTo(1));
        final cta = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Next Exercise'),
        );
        expect(cta.onPressed, isNull);
      },
    );

    testWidgets(
      'completes Visual Clue Wire (Q1), Context Clash Fixer (Q2), and Clue Wire (Q3) to Mastery',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(payload: raw);

        String? navigatedTo;
        final router = GoRouter(
          initialLocation: '/practice',
          routes: [
            GoRoute(
              path: '/practice',
              builder: (_, _) =>
                  ContextCluesPracticeScreen(level: 1, assetBundle: bundle),
            ),
            GoRoute(
              path: '/game',
              builder: (_, state) {
                navigatedTo = state.uri.toString();
                return const Scaffold(body: Text('Mastery Target'));
              },
            ),
          ],
        );

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (context, _) => MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Q1: Clue Wire
        await tester.ensureVisible(find.text('bargain'));
        await tester.tap(find.text('bargain'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('a very good price'));
        await tester.tap(find.text('a very good price'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('tiny'));
        await tester.tap(find.text('tiny'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('extremely little'));
        await tester.tap(find.text('extremely little'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next Exercise'));
        await tester.pumpAndSettle();

        // Q2: Clash Fixer
        expect(find.byType(PracticeClashFixerCard), findsOneWidget);
        await tester.tap(find.text('one hard knock could break them easily'));
        await tester.pumpAndSettle();

        // Tap trap first to verify coaching
        await tester.tap(find.text('heavy'));
        await tester.pumpAndSettle();
        expect(find.textContaining('describes weight'), findsOneWidget);

        // Tap right repair
        await tester.tap(find.text('fragile'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next Exercise'));
        await tester.pumpAndSettle();

        // Q3: Clue Wire
        expect(find.byType(PracticeClueWireBoard), findsOneWidget);
        await tester.tap(find.text('fragile'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('easy to break'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('bargain'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('a very good price'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Quiz'));
        await tester.pumpAndSettle();

        expect(
          navigatedTo,
          '/game?category=vocabulary&gameType=contextClues&level=1',
        );
      },
    );

    testWidgets('AppBar hint icon reveals hint text cleanly', (tester) async {
      final raw = File(
        'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
      ).readAsStringSync();
      final bundle = _DelayedAssetBundle(payload: raw);

      await tester.pumpWidget(
        wrapScreen(const ContextCluesPracticeScreen(level: 1), bundle: bundle),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Check each phrase after the comma:'),
        findsOneWidget,
      );
    });

    testWidgets('shows GameErrorView on load failure and retries cleanly', (
      tester,
    ) async {
      final raw = File(
        'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
      ).readAsStringSync();
      final bundle = _DelayedAssetBundle(payload: raw, shouldFail: true);

      await tester.pumpWidget(
        wrapScreen(const ContextCluesPracticeScreen(level: 1), bundle: bundle),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsOneWidget);

      bundle.shouldFail = false;
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsNothing);
      expect(find.byType(PracticeClueWireBoard), findsOneWidget);
    });
  });
}

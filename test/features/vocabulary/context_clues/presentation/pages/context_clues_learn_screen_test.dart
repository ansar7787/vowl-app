import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_learn_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_highlighter_card.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/learn_reply_check_card.dart';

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

  group('ContextCluesLearnScreen', () {
    testWidgets(
      'shows GameShimmerLoading (never CircularProgressIndicator) and loads Swipe Highlighter Card',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(
          payload: raw,
          delay: const Duration(milliseconds: 60),
        );

        await tester.pumpWidget(
          wrapScreen(const ContextCluesLearnScreen(level: 1), bundle: bundle),
        );

        expect(find.byType(GameShimmerLoading), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pumpAndSettle();

        expect(find.byType(LearnHighlighterCard), findsOneWidget);
        expect(find.text('Context Clues (1/3)'), findsOneWidget);
        expect(find.text('Show Clue'), findsOneWidget);
        expect(find.byType(LearnReplyCheckCard), findsNothing);
        verify(() => mockTts.preWarm()).called(greaterThanOrEqualTo(1));
      },
    );

    testWidgets(
      'tapping clue words unlocks Margin Note and Live Reply Check, then advances to Practice',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(payload: raw);

        String? navigatedTo;
        final router = GoRouter(
          initialLocation: '/learn',
          routes: [
            GoRoute(
              path: '/learn',
              builder: (_, _) =>
                  ContextCluesLearnScreen(level: 1, assetBundle: bundle),
            ),
            GoRoute(
              path: '/practice',
              builder: (_, state) {
                navigatedTo = state.uri.toString();
                return const Scaffold(body: Text('Practice Target'));
              },
            ),
          ],
        );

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
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpAndSettle();

        // Tap a supporting helper word ('market,') to reveal plain-English gloss
        await tester.ensureVisible(find.text('market,'));
        await tester.tap(find.text('market,'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('outdoor place with many sellers'),
          findsOneWidget,
        );

        // Word 1: clue counter updates 0/2 -> 1/2 -> Unlocked
        expect(find.text('0/2 clues'), findsOneWidget);
        await tester.ensureVisible(find.text('good'));
        await tester.tap(find.text('good'));
        await tester.pumpAndSettle();
        expect(find.text('1/2 clues'), findsOneWidget);
        await tester.ensureVisible(find.text('price.'));
        await tester.tap(find.text('price.'));
        await tester.pumpAndSettle();
        expect(find.text('Unlocked'), findsOneWidget);

        expect(find.text('BARGAIN = a very good price'), findsOneWidget);
        expect(find.byType(LearnReplyCheckCard), findsOneWidget);

        // Select natural reply
        await tester.ensureVisible(
          find.textContaining('costs much less than I expected'),
        );
        await tester.tap(
          find.textContaining('costs much less than I expected'),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Next Word'));
        await tester.pumpAndSettle();
        expect(find.text('Context Clues (2/3)'), findsOneWidget);

        // Word 2: use Show Clue assist + natural reply
        await tester.tap(find.text('Show Clue'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.textContaining('hardly any space'),
        );
        await tester.tap(find.textContaining('hardly any space'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next Word'));
        await tester.pumpAndSettle();

        expect(find.text('Context Clues (3/3)'), findsOneWidget);

        // Word 3: Show Clue + natural reply + Start Practice
        await tester.tap(find.text('Show Clue'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.textContaining('Put it down slowly'));
        await tester.tap(find.textContaining('Put it down slowly'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Practice'));
        await tester.pumpAndSettle();

        expect(
          navigatedTo,
          '/practice?category=vocabulary&gameType=contextClues&level=1',
        );
      },
    );

    testWidgets('renders Level 11 placeholder batch cleanly without crash', (
      tester,
    ) async {
      final raw = File(
        'assets/curriculum/vocabulary/contextClues_learn_11_20.json',
      ).readAsStringSync();
      final bundle = _DelayedAssetBundle(payload: raw);

      await tester.pumpWidget(
        wrapScreen(const ContextCluesLearnScreen(level: 11), bundle: bundle),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LearnHighlighterCard), findsOneWidget);
      expect(find.text('Context Clues (1/3)'), findsOneWidget);
    });

    testWidgets('shows GameErrorView on load failure and retries cleanly', (
      tester,
    ) async {
      final raw = File(
        'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
      ).readAsStringSync();
      final bundle = _DelayedAssetBundle(payload: raw, shouldFail: true);

      await tester.pumpWidget(
        wrapScreen(const ContextCluesLearnScreen(level: 1), bundle: bundle),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsOneWidget);

      bundle.shouldFail = false;
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pumpAndSettle();

      expect(find.byType(GameErrorView), findsNothing);
      expect(find.byType(LearnHighlighterCard), findsOneWidget);
    });
  });
}

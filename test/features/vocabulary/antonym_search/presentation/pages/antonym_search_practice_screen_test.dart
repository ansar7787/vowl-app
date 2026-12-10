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
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_practice_screen.dart';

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
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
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

  group('AntonymSearchPracticeScreen', () {
    testWidgets(
      'shows GameShimmerLoading (never CircularProgressIndicator) and renders Story Reverser',
      (tester) async {
        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
        ).readAsStringSync();
        final bundle = _DelayedAssetBundle(
          payload: raw,
          delay: const Duration(milliseconds: 80),
        );

        await tester.pumpWidget(
          wrapScreen(
            const AntonymSearchPracticeScreen(level: 1),
            bundle: bundle,
          ),
        );
        await tester.pump();

        expect(find.byType(GameShimmerLoading), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        expect(find.text('Practice'), findsOneWidget);
        expect(find.text('0% done'), findsOneWidget);
        expect(find.text('Replace 2 highlighted words'), findsOneWidget);
        expect(find.text('stingy'), findsWidgets);
      },
    );

    testWidgets(
      'completes Story Reverser, Counter-Dialogue, AppBar Hint, and Mastery routing',
      (tester) async {
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final router = GoRouter(
          initialLocation: '/practice',
          routes: [
            GoRoute(
              path: '/practice',
              builder: (context, _) =>
                  const AntonymSearchPracticeScreen(level: 1),
            ),
            GoRoute(
              path: '/game',
              builder: (context, _) =>
                  const Scaffold(body: Text('MASTERY_DESTINATION')),
            ),
          ],
        );

        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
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

        // AppBar Hint toggles hint box
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();
        expect(
          find.textContaining("Reverse 'stingy' and 'sad'"),
          findsOneWidget,
        );

        // Wrong pick shows diagnostic trap explanation
        await tester.tap(find.text('frugal'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('careful with money (a positive trait)'),
          findsOneWidget,
        );

        // Correct picks complete Exercise 1 (Story Reverser)
        await tester.tap(find.text('generous'));
        await tester.pumpAndSettle();
        expect(find.text('50% done'), findsOneWidget);
        expect(find.text('Replace 1 highlighted word'), findsOneWidget);

        await tester.tap(find.text('happy'));
        await tester.pumpAndSettle();
        expect(find.text('100% done'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        // Exercise 2: Counter-Dialogue
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Message'), findsOneWidget);

        await tester.tap(find.text('lend'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('rich'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Check Answer'));
        await tester.pumpAndSettle();
        expect(find.text('Next'), findsOneWidget);

        // Exercise 3: Story Reverser -> Mastery route
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('empty'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('bottom'));
        await tester.pumpAndSettle();
        expect(find.text('Start Challenge'), findsOneWidget);

        await tester.tap(find.text('Start Challenge'));
        await tester.pumpAndSettle();
        expect(find.text('MASTERY_DESTINATION'), findsOneWidget);
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_learn_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_glue_lab_card.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_sibling_strip.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_tricky_pairs_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const items = [
    CollocationLearnItem(
      id: 'L1_Q1',
      level: 1,
      cefr: 'A2',
      register: 'Workplace',
      topicEmoji: '🚗',
      sceneLabel: 'Morning Commute',
      anchor: 'HEAVY',
      partner: 'TRAFFIC',
      pair: 'heavy traffic',
      sentenceWithSlot: 'We got stuck in ___ traffic on the bridge.',
      naturalnessTests: [
        CollocationNaturalnessTest(
          word: 'BIG',
          isNatural: false,
          naturalnessScore: 20,
          feedback: "'Big traffic' is clunky.",
          alternativePairs: ['big city', 'big deal'],
        ),
        CollocationNaturalnessTest(
          word: 'HEAVY',
          isNatural: true,
          naturalnessScore: 100,
          feedback: '100% natural!',
        ),
      ],
      coreRule: 'Use HEAVY for dense traffic and rain.',
      siblingPairs: [
        CollocationSiblingPair(pair: 'heavy rain', audioText: 'heavy rain'),
      ],
      textToSpeak: 'We got stuck in heavy traffic on the bridge.',
    ),
    CollocationLearnItem(
      id: 'L1_Q2',
      level: 1,
      cefr: 'A2',
      topicEmoji: '⏰',
      sceneLabel: 'Morning Routine',
      anchor: 'SET',
      partner: 'AN ALARM',
      pair: 'set an alarm',
      sentenceWithSlot: 'Did you ___ an alarm for six?',
      naturalnessTests: [
        CollocationNaturalnessTest(
          word: 'PUT',
          isNatural: false,
          naturalnessScore: 20,
          feedback: 'Use SET for clocks.',
        ),
        CollocationNaturalnessTest(
          word: 'SET',
          isNatural: true,
          naturalnessScore: 100,
          feedback: '100% natural!',
        ),
      ],
      coreRule: 'Use SET for alarms and timers.',
      siblingPairs: [],
      textToSpeak: 'Did you set an alarm for six?',
    ),
  ];

  Widget wrap(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  testWidgets(
    'shows GameShimmerLoading while loading (never CircularProgressIndicator)',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          CollocationsLearnScreen(
            level: 1,
            loader: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
              return items;
            },
          ),
        ),
      );
      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('shows GameErrorView on load failure and retries cleanly', (
    tester,
  ) async {
    var shouldFail = true;
    await tester.pumpWidget(
      wrap(
        CollocationsLearnScreen(
          level: 1,
          loader: (_) async {
            if (shouldFail) throw Exception('boom');
            return items;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.byType(CollocationGlueLabCard), findsOneWidget);
  });

  testWidgets('tests clunky vs natural word, unlocks siblings, and completes', (
    tester,
  ) async {
    var completed = false;
    await tester.pumpWidget(
      wrap(
        CollocationsLearnScreen(
          level: 1,
          loader: (_) async => items,
          onPhaseComplete: () => completed = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tapping disabled Next shows nudge
    await tester.tap(find.text('Next (1/2)'));
    await tester.pumpAndSettle();
    expect(find.text('Choose the natural word above first.'), findsOneWidget);

    // Tap clunky word -> stays locked & shows alternative pairs
    await tester.ensureVisible(find.text('BIG'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BIG'));
    await tester.pumpAndSettle();
    expect(find.text('Workplace'), findsOneWidget);
    expect(find.text("Doesn't fit (20%)"), findsOneWidget);
    expect(find.text('BIG usually goes with:'), findsOneWidget);
    expect(find.text('big city'), findsOneWidget);
    expect(find.byType(CollocationSiblingStrip), findsNothing);

    // Tap natural word -> unlocks Natural match + siblings
    await tester.ensureVisible(find.text('HEAVY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HEAVY'));
    await tester.pumpAndSettle();
    expect(find.text('Natural match'), findsOneWidget);
    expect(find.byType(CollocationSiblingStrip), findsOneWidget);
    expect(find.text('heavy rain'), findsOneWidget);

    // Advance to item 2, test back button, then finish
    await tester.tap(find.text('Next (1/2)'));
    await tester.pumpAndSettle();
    expect(find.text('Word Pairs: set an alarm'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Word Pairs: heavy traffic'), findsOneWidget);

    await tester.ensureVisible(find.text('HEAVY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HEAVY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next (1/2)'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('SET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SET'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Practice'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
  });

  testWidgets('surfaces and dismisses missed tricky pairs from local vault', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      CollocationMistakeVault.storageKey: [
        '{"pair":"make a decision","trap":"did a decision","family":"make vs do","streak":0,"missedCount":1}',
        '{"pair":"do the dishes","trap":"make the dishes","family":"make vs do","streak":0,"missedCount":1}',
      ],
    });
    await tester.pumpWidget(
      wrap(CollocationsLearnScreen(level: 1, loader: (_) async => items)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CollocationTrickyPairsBanner), findsOneWidget);
    expect(find.text('Pattern to watch: make vs do'), findsOneWidget);
    expect(find.text('make a decision (not did a decision)'), findsOneWidget);

    final dismissFinder = find.descendant(
      of: find.byType(CollocationTrickyPairsBanner),
      matching: find.byIcon(Icons.close_rounded),
    );
    await tester.ensureVisible(dismissFinder.first);
    await tester.pumpAndSettle();
    await tester.tap(dismissFinder.first);
    await tester.pumpAndSettle();
    expect(find.text('make a decision (not did a decision)'), findsNothing);
    expect(find.byType(CollocationTrickyPairsBanner), findsOneWidget);
  });
}

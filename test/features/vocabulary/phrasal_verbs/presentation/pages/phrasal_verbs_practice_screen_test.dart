import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_practice_screen.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_action_domino_view.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_daily_pair_view.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_split_or_stick_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const sampleExercises = <PhrasalPracticeExercise>[
    ActionDominoExercise(
      id: 'P1',
      level: 1,
      cefr: 'A2',
      word: 'WAKE UP',
      hint: 'Rise into awareness.',
      triggerEmoji: '⏰',
      trigger: 'Alarm rings at 6 AM.',
      outcome: 'You open your eyes.',
      verb: 'WAKE',
      candidates: [
        DominoCandidate(
          particle: 'OUT',
          phrase: 'WAKE OUT',
          isCorrect: false,
          feedback: 'Not natural English.',
        ),
        DominoCandidate(
          particle: 'UP',
          phrase: 'WAKE UP',
          isCorrect: true,
          feedback: 'Exact match!',
        ),
      ],
      textToSpeak: 'Wake up.',
    ),
    SplitOrStickExercise(
      id: 'P2',
      level: 1,
      cefr: 'A2',
      word: 'TURN ON',
      hint: 'Full nouns work in both tracks.',
      pill: 'the lamp',
      isPronoun: false,
      sentencePrefix: 'Please',
      verb: 'turn',
      particle: 'on',
      sentenceSuffix: 'now.',
      validTracks: {'split', 'together'},
      splitFeedback: 'Split works!',
      togetherFeedback: 'Together works!',
    ),
    DailyPairExercise(
      id: 'P3',
      level: 1,
      cefr: 'A2',
      word: 'WAKE UP / GET UP',
      hint: 'UP for both steps.',
      title: 'Morning Routine',
      step1Cue: 'Eyes open in bed:',
      step1Verb: 'WAKE',
      step1Target: 'UP',
      step1Options: ['UP', 'OFF'],
      step2Cue: 'Stand up out of bed:',
      step2Verb: 'GET',
      step2Target: 'UP',
      step2Options: ['UP', 'IN'],
      explanation: 'Wake up then get up!',
    ),
  ];

  Widget wrap(WidgetTester tester, Widget child) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  testWidgets('renders GameShimmerLoading while loading', (tester) async {
    await tester.pumpWidget(
      wrap(
        tester,
        PhrasalVerbsPracticeScreen(
          level: 1,
          loader: (_) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return sampleExercises;
          },
        ),
      ),
    );
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('renders GameErrorView on error and recovers on retry', (
    tester,
  ) async {
    var fail = true;
    await tester.pumpWidget(
      wrap(
        tester,
        PhrasalVerbsPracticeScreen(
          level: 1,
          loader: (_) async {
            if (fail) throw Exception('err');
            return sampleExercises;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    fail = false;
    await tester.ensureVisible(find.text('TRY AGAIN'));
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeActionDominoView), findsOneWidget);
  });

  testWidgets(
    'plays Domino, 2/2 Split-or-Stick, Daily Pair, AppBar Hint, and completes',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        wrap(
          tester,
          PhrasalVerbsPracticeScreen(
            level: 1,
            loader: (_) async => sampleExercises,
            onCompleted: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar Hint button toggles hint banner
      await tester.tap(find.byTooltip('Hint'));
      await tester.pumpAndSettle();
      expect(find.text('Rise into awareness.'), findsOneWidget);

      // 1. Domino wrong then right
      await tester.ensureVisible(find.text('WAKE OUT'));
      await tester.tap(find.text('WAKE OUT'));
      await tester.pumpAndSettle();
      expect(find.text('Not natural English.'), findsOneWidget);

      await tester.ensureVisible(find.text('WAKE UP'));
      await tester.tap(find.text('WAKE UP'));
      await tester.pumpAndSettle();
      expect(find.text('Exact match!'), findsOneWidget);

      await tester.tap(find.text('Next Exercise'));
      await tester.pumpAndSettle();

      // 2. Split-or-Stick requires 2/2 for nouns
      expect(find.byType(PracticeSplitOrStickView), findsOneWidget);
      await tester.ensureVisible(find.text('TRACK A • SPLIT'));
      await tester.tap(find.text('TRACK A • SPLIT'));
      await tester.pumpAndSettle();
      expect(find.text('Split works!'), findsOneWidget);
      // Still locked until Track B is also tapped
      await tester.tap(find.text('Complete Above'));
      await tester.pumpAndSettle();
      expect(find.byType(PracticeSplitOrStickView), findsOneWidget);

      await tester.ensureVisible(find.text('TRACK B • TOGETHER'));
      await tester.tap(find.text('TRACK B • TOGETHER'));
      await tester.pumpAndSettle();
      expect(find.text('Together works!'), findsOneWidget);

      await tester.tap(find.text('Next Exercise'));
      await tester.pumpAndSettle();

      // 3. Daily Pair
      expect(find.byType(PracticeDailyPairView), findsOneWidget);
      await tester.ensureVisible(find.text('UP').first);
      await tester.tap(find.text('UP').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('UP').last);
      await tester.tap(find.text('UP').last);
      await tester.pumpAndSettle();
      expect(find.text('Wake up then get up!'), findsOneWidget);

      await tester.tap(find.text('Enter Mastery'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_practice_screen.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_translate_bar.dart';

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHapticService mockHaptic;

  const sampleExercises = <AcademicPracticeExercise>[
    CasePairingExercise(
      word: 'METHOD',
      academicField: 'Science',
      phonetic: '/ˈmeθ.əd/',
      question: 'Match each noun to the scenario:',
      hint: 'Steps vs outcome.',
      scenarioA: 'A baker follows five numbered steps.',
      scenarioB: 'The shop counts total loaves sold.',
      wordChips: ['METHOD', 'RESULT'],
      correctMapping: {'A': 'METHOD', 'B': 'RESULT'},
      feedbackCorrect: 'Spot on! Steps = METHOD.',
      feedbackWrong: 'Swap your pairs.',
    ),
    ClauseSkeletonExercise(
      word: 'RESULT',
      academicField: 'Education',
      phonetic: '/rɪˈzʌlt/',
      question: 'Build the sentence:',
      hint: 'Outcome first.',
      anchorConnector: 'as a result of',
      orderedChunks: ['Scores rose', 'as a result of', 'daily', 'practice.'],
      targetChunkIndex: 1,
      explanation: 'Clean cause-effect link.',
    ),
    LogicRadarExercise(
      word: 'COMPARE',
      academicField: 'Business',
      phonetic: '/kəmˈpeər/',
      question: 'Tap the illogical word, then repair it:',
      hint: 'Find the contradictory verb.',
      tokens: [
        RadarToken(text: 'To pick', isAcademic: false, isFlawed: false),
        RadarToken(text: 'best,', isAcademic: false, isFlawed: false),
        RadarToken(text: 'managers', isAcademic: false, isFlawed: false),
        RadarToken(text: 'HIDE', isAcademic: true, isFlawed: true),
        RadarToken(text: 'prices.', isAcademic: false, isFlawed: false),
      ],
      flawedWord: 'HIDE',
      repairOptions: ['COMPARE', 'REPEAT'],
      correctRepair: 'COMPARE',
      feedbackPerOption: ['Fixed! Compare prices.', 'Not repeat.'],
    ),
  ];

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    mockHaptic = _MockHapticService();
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() async {
    await di.sl.reset();
    VowlMotion.lowAnimationModeOverride.value = false;
  });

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
          AcademicWordPracticeScreen(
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
    },
  );

  testWidgets('shows GameErrorView on load error and recovers on retry', (
    tester,
  ) async {
    var fail = true;
    await tester.pumpWidget(
      wrap(
        AcademicWordPracticeScreen(
          level: 1,
          loader: (_) async {
            if (fail) throw Exception('error');
            return sampleExercises;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    fail = false;
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.text('Match the Words'), findsOneWidget);
  });

  testWidgets(
    'completes CasePairing (including Try Again), ClauseSkeleton, and LogicRadar via single CTA',
    (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var completed = false;
      await tester.pumpWidget(
        wrap(
          AcademicWordPracticeScreen(
            level: 1,
            loader: (_) async => sampleExercises,
            onPhaseComplete: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // AppBar hint toggle
      await tester.tap(find.byTooltip('Hint'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('academic_practice_hint_banner')),
        findsOneWidget,
      );

      // Mode 1: Wrong pairing -> Try Again
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_chip_RESULT')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_chip_RESULT')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_case_A')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_case_A')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_chip_METHOD')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_chip_METHOD')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_case_B')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_case_B')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Try Again'), findsWidgets);
      expect(find.text('Swap your pairs.'), findsOneWidget);

      // Retry & solve Mode 1
      await tester.tap(find.text('Try Again').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_chip_METHOD')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_chip_METHOD')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_case_A')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_case_A')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_chip_RESULT')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_chip_RESULT')));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.ensureVisible(
        find.byKey(const Key('practice_pairing_case_B')),
      );
      await tester.tap(find.byKey(const Key('practice_pairing_case_B')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Spot on! Steps = METHOD.'), findsOneWidget);
      // Hint banner, Pairing card, and Well Done callout banner all expose translation controls
      expect(find.byType(AcademicWordTranslateBar), findsNWidgets(3));

      await tester.tap(find.text('Next Exercise'));
      await tester.pumpAndSettle();

      // Mode 2: Clause Skeleton
      expect(find.text('Build the Sentence'), findsOneWidget);
      expect(find.byType(AcademicWordTranslateBar), findsAtLeastNWidgets(1));
      for (final chunk in [
        'Scores rose',
        'as a result of',
        'daily',
        'practice.',
      ]) {
        final chunkFinder = find.text(chunk).last;
        await tester.ensureVisible(chunkFinder);
        await tester.tap(chunkFinder);
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Clean cause-effect link.'), findsOneWidget);

      await tester.tap(find.text('Next Exercise'));
      await tester.pumpAndSettle();

      // Mode 3: Logic Radar
      expect(find.text('Find & Fix the Mistake'), findsOneWidget);
      expect(find.byType(AcademicWordTranslateBar), findsAtLeastNWidgets(1));
      // Tap non-flawed token first -> shows clue
      await tester.tap(find.byKey(const Key('practice_radar_token_0')));
      await tester.pumpAndSettle();
      expect(find.text('Look Closely'), findsOneWidget);

      // Tap flawed token -> reveals repair options
      await tester.tap(find.byKey(const Key('practice_radar_token_3')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('practice_radar_repair_COMPARE')),
      );
      await tester.tap(find.byKey(const Key('practice_radar_repair_COMPARE')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Challenge'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );
}

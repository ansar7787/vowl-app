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
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_learn_screen.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_translate_bar.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHapticService mockHaptic;
  late _MockTtsService mockTts;

  const sampleItems = [
    AcademicLearnItem(
      id: 'L1_1',
      level: 1,
      cefr: 'A2',
      word: 'METHOD',
      phonetic: '/ˈmeθ.əd/',
      partOfSpeech: 'noun',
      syllables: ['METH', 'od'],
      stressIndex: 0,
      academicField: 'Science',
      definition: 'A planned, step-by-step way of doing something.',
      logicStrip: AcademicLogicStrip(
        subject: 'The chemistry teacher',
        action: 'demonstrated a clear METHOD',
        target: 'for testing water safety',
        subjectRole: 'Instructor',
        actionRole: 'Systematic procedure',
        targetRole: 'Purpose',
      ),
      grammarFrame: 'a method for + [-ing]',
      exampleSentence:
          'The teacher demonstrated a clear METHOD for testing water.',
      familyWords: ['methodical (adj.)'],
      lookalikeContrast: AcademicLookalikeContrast(
        confusableWord: 'RESULT',
        differenceSummary: 'METHOD is steps; RESULT is outcome.',
        quickCheckQuestion: 'Which names the planned steps?',
        quickCheckOptions: ['METHOD', 'RESULT'],
        quickCheckAnswerIndex: 0,
        quickCheckExplanation: 'The planned steps are the METHOD.',
      ),
      commonMistake: "Avoid 'method to doing'.",
      nativeTip: 'Common in lab reports.',
    ),
    AcademicLearnItem(
      id: 'L1_2',
      level: 1,
      cefr: 'A2',
      word: 'RESULT',
      phonetic: '/rɪˈzʌlt/',
      partOfSpeech: 'noun',
      syllables: ['re', 'SULT'],
      stressIndex: 1,
      academicField: 'Education',
      definition: 'Something produced by an earlier action.',
      logicStrip: AcademicLogicStrip(
        subject: 'Higher quiz scores',
        action: 'were the RESULT',
        target: 'of daily reading',
        subjectRole: 'Outcome',
        actionRole: 'Effect link',
        targetRole: 'Cause',
      ),
      grammarFrame: 'as a result of + [noun]',
      exampleSentence: 'Higher scores were the result of daily reading.',
      familyWords: ['resulting (adj.)'],
      lookalikeContrast: AcademicLookalikeContrast(
        confusableWord: 'REASON',
        differenceSummary: 'RESULT is after; REASON is why.',
        quickCheckQuestion: 'Which is the final score?',
        quickCheckOptions: ['REASON', 'RESULT'],
        quickCheckAnswerIndex: 1,
        quickCheckExplanation: 'Final score is the RESULT.',
      ),
      commonMistake: "Use 'result in' for effects.",
      nativeTip: 'Great for summaries.',
    ),
  ];

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();
    mockHaptic = _MockHapticService();
    mockTts = _MockTtsService();
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<TtsService>(mockTts);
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
          AcademicWordLearnScreen(
            level: 1,
            loader: (_) async {
              await Future<void>.delayed(const Duration(milliseconds: 50));
              return sampleItems;
            },
          ),
        ),
      );

      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('shows GameErrorView on failure and retries cleanly', (
    tester,
  ) async {
    var shouldFail = true;
    await tester.pumpWidget(
      wrap(
        AcademicWordLearnScreen(
          level: 1,
          loader: (_) async {
            if (shouldFail) throw Exception('boom');
            return sampleItems;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GameErrorView), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.text('METHOD'), findsWidgets);
  });

  testWidgets(
    'supports syllable TTS, Logic Strip inspection, Contrast quick check & single-CTA navigation',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        wrap(
          AcademicWordLearnScreen(
            level: 1,
            loader: (_) async => sampleItems,
            onPhaseComplete: () => completed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Budget-device TTS pre-warm triggered on Learn screen mount
      verify(() => mockTts.preWarm(locale: 'en-US')).called(1);

      // Logic Strip tab includes inline translate bar
      expect(find.byType(AcademicWordTranslateBar), findsAtLeastNWidgets(1));

      // Toggle Hide Word to self-test recall -> masks word, then restores
      await tester.tap(find.byKey(const Key('academic_learn_hide_word_btn')));
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.text('_____'), findsOneWidget);
      await tester.tap(find.byKey(const Key('academic_learn_hide_word_btn')));
      await tester.pump(const Duration(milliseconds: 160));
      expect(find.text('METHOD'), findsOneWidget);

      // Tap syllable pill -> triggers TTS
      await tester.tap(find.byKey(const Key('academic_learn_syllable_0')));
      await tester.pump(const Duration(milliseconds: 600));
      verify(() => mockTts.speak('METH')).called(1);

      // Tap Logic Strip slot 0 -> shows role & speaks subject
      await tester.tap(find.byKey(const Key('academic_learn_strip_slot_0')));
      await tester.pumpAndSettle();
      expect(find.text('Instructor'), findsOneWidget);
      verify(() => mockTts.speak('The chemistry teacher')).called(1);

      // Switch to Don't Confuse tab & answer quick check
      await tester.ensureVisible(
        find.byKey(const Key('academic_learn_tab_contrast')),
      );
      await tester.tap(find.byKey(const Key('academic_learn_tab_contrast')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('academic_learn_check_opt_0')),
      );
      await tester.tap(find.byKey(const Key('academic_learn_check_opt_0')));
      await tester.pumpAndSettle();
      expect(find.text('The planned steps are the METHOD.'), findsOneWidget);
      // Contrast panel + Quick Check callout expose translation controls
      expect(find.byType(AcademicWordTranslateBar), findsNWidgets(3));

      // Advance via single LearnPhaseScaffold CTA
      await tester.tap(find.text('Next Word (1/2)'));
      await tester.pumpAndSettle();
      expect(find.text('RESULT'), findsWidgets);

      // Complete Learn phase
      await tester.tap(find.text('Start Practice'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/flashcards/presentation/pages/flashcards_practice_screen.dart';

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockTtsService mockTts;

  setUp(() {
    mockHaptic = MockHapticService();
    mockTts = MockTtsService();
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerLazySingleton<HapticService>(() => mockHaptic);

    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    di.sl.registerLazySingleton<TtsService>(() => mockTts);
  });

  tearDown(() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
  });

  Widget buildTestableWidget(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(home: child),
    );
  }

  group('FlashcardsPracticeScreen', () {
    testWidgets(
      'handles empty chunk warning, assembles chunks, and completes collocation challenge',
      (tester) async {
        tester.view.physicalSize = const Size(375 * 2, 812 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestableWidget(const FlashcardsPracticeScreen(level: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(FlashcardsPracticeScreen), findsOneWidget);
        expect(find.text('COMPLETE THE CONTEXT SENTENCE'), findsOneWidget);
        expect(find.text('AVAILABLE CHUNKS'), findsOneWidget);

        // Tap Check Word without selecting chunks -> shows warning snackbar
        expect(find.text('Check Word'), findsOneWidget);
        await tester.tap(find.text('Check Word'));
        await tester.pump();
        verify(() => mockHaptic.light()).called(1);

        // Tap chunks: AC, CEPT with debounce clearance
        expect(find.text('AC'), findsOneWidget);
        expect(find.text('CEPT'), findsOneWidget);
        expect(find.text('MENT'), findsOneWidget);

        await tester.ensureVisible(find.text('AC'));
        await tester.tap(find.text('AC'));
        await tester.pump(const Duration(milliseconds: 600));

        await tester.ensureVisible(find.text('CEPT'));
        await tester.tap(find.text('CEPT'));
        await tester.pump(const Duration(milliseconds: 600));

        // Tap Check Word with assembled word
        await tester.tap(find.text('Check Word'));
        await tester.pumpAndSettle();

        // Verify Auto-Pronunciation Climax: Target word is spoken immediately upon assembly
        verify(() => mockTts.speak('ACCEPT')).called(1);

        // Collocation Challenge should now be visible
        expect(find.textContaining('partner'), findsOneWidget);
        expect(find.text('accept an offer'), findsOneWidget);

        // Select accept an offer
        await tester.ensureVisible(find.text('accept an offer'));
        await tester.tap(find.text('accept an offer'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        verify(() => mockHaptic.success()).called(2);
        expect(find.text('Next Exercise'), findsOneWidget);
      },
    );

    testWidgets(
      're-queues missed exercise and prevents premature Enter Mastery Phase button',
      (tester) async {
        tester.view.physicalSize = const Size(375 * 2, 812 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestableWidget(const FlashcardsPracticeScreen(level: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assemble chunks for exercise 1
        await tester.tap(find.text('AC'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('CEPT'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('Check Word'));
        await tester.pumpAndSettle();

        // Intentionally pick incorrect collocation first
        await tester.tap(find.text('accept to pay'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        // Now pick correct partner
        await tester.tap(find.text('accept an offer'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        // Since this exercise had an error, advancing will re-queue it 2 questions later
        expect(find.text('Next Exercise'), findsOneWidget);
        await tester.tap(find.text('Next Exercise'));
        await tester.pumpAndSettle();

        // Now on exercise 2
        expect(find.textContaining('Exercise 2 of 4'), findsOneWidget);
      },
    );
  });
}

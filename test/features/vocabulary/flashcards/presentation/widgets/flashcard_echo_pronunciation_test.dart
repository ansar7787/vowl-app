import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/features/vocabulary/flashcards/presentation/widgets/flashcard_echo_pronunciation.dart';

class MockSpeechService extends Mock implements SpeechService {}

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(ListenMode.confirmation);
    registerFallbackValue((List<String> _, bool _) {});
    registerFallbackValue(() {});
  });

  late MockSpeechService mockSpeech;
  late MockHapticService mockHaptic;

  setUp(() {
    mockSpeech = MockSpeechService();
    mockHaptic = MockHapticService();

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    when(() => mockSpeech.initializeStt()).thenAnswer((_) async => true);
    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.stop()).thenAnswer((_) async {});
    when(() => mockSpeech.cancel()).thenAnswer((_) async {});

    if (di.sl.isRegistered<SpeechService>()) {
      di.sl.unregister<SpeechService>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerLazySingleton<SpeechService>(() => mockSpeech);
    di.sl.registerLazySingleton<HapticService>(() => mockHaptic);
  });

  tearDown(() {
    if (di.sl.isRegistered<SpeechService>()) {
      di.sl.unregister<SpeechService>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
  });

  Widget buildTestable(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(home: Scaffold(body: child)),
    );
  }

  group('FlashcardEchoPronunciation', () {
    testWidgets(
      'uses en-US confirmation mode and verifies final result delivered after manual stop',
      (tester) async {
        SpeechResultCallback? capturedOnResult;
        VoidCallback? capturedOnDone;
        bool verifiedCallbackFired = false;

        when(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: any(named: 'localeId'),
            pauseFor: any(named: 'pauseFor'),
            listenMode: any(named: 'listenMode'),
          ),
        ).thenAnswer((invocation) async {
          capturedOnResult =
              invocation.namedArguments[#onResult] as SpeechResultCallback?;
          capturedOnDone =
              invocation.namedArguments[#onDone] as VoidCallback?;
        });

        await tester.pumpWidget(
          buildTestable(
            FlashcardEchoPronunciation(
              targetWord: 'AVOID',
              syllables: const ['A', 'VOID'],
              stressedIndex: 1,
              isDark: false,
              onVerified: () => verifiedCallbackFired = true,
            ),
          ),
        );
        await tester.pump();

        // Tap Practice Speaking
        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();

        verify(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: 'en-US',
            pauseFor: const Duration(seconds: 4),
            listenMode: ListenMode.confirmation,
          ),
        ).called(1);

        expect(find.text('Listening... Say "AVOID"'), findsOneWidget);

        // Wait past 180ms button debounce, then tap stop BEFORE final result arrives
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Listening... Say "AVOID"'));
        await tester.pump();

        // Should enter finalizing state instead of dropping late final results
        expect(find.text('Checking pronunciation...'), findsOneWidget);
        verify(() => mockSpeech.stop()).called(1);

        // Late final result arrives after stop() (split-syllable "a void")
        capturedOnResult?.call(['a void'], true);
        await tester.pump();

        expect(find.text('Pronunciation Verified ✓'), findsOneWidget);
        expect(verifiedCallbackFired, isTrue);

        // Subsequent onDone does not revert verified state
        capturedOnDone?.call();
        await tester.pump();
        expect(find.text('Pronunciation Verified ✓'), findsOneWidget);
      },
    );

    testWidgets(
      'displays live partial transcript and handles no-speech failure with retry',
      (tester) async {
        SpeechResultCallback? capturedOnResult;
        VoidCallback? capturedOnDone;

        when(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: any(named: 'localeId'),
            pauseFor: any(named: 'pauseFor'),
            listenMode: any(named: 'listenMode'),
          ),
        ).thenAnswer((invocation) async {
          capturedOnResult =
              invocation.namedArguments[#onResult] as SpeechResultCallback?;
          capturedOnDone =
              invocation.namedArguments[#onDone] as VoidCallback?;
        });

        await tester.pumpWidget(
          buildTestable(
            const FlashcardEchoPronunciation(
              targetWord: 'AUTHENTIC',
              syllables: ['AU', 'THEN', 'TIC'],
              stressedIndex: 1,
              isDark: false,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();

        // Partial unrelated word shows live heard text
        capturedOnResult?.call(['hello'], false);
        await tester.pump();
        expect(find.text('Heard "hello"...'), findsOneWidget);

        // Engine finishes without match
        capturedOnDone?.call();
        await tester.pump();
        expect(find.text('Heard "hello" • Tap to retry'), findsOneWidget);

        // Retry with no speech detected
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Heard "hello" • Tap to retry'));
        await tester.pump();
        capturedOnDone?.call();
        await tester.pump();

        expect(find.text('No speech detected • Tap to retry'), findsOneWidget);
      },
    );

    testWidgets(
      'shows clear feedback when microphone permission / STT init fails',
      (tester) async {
        when(() => mockSpeech.initializeStt()).thenAnswer((_) async => false);

        await tester.pumpWidget(
          buildTestable(
            const FlashcardEchoPronunciation(
              targetWord: 'ACCEPT',
              syllables: ['AC', 'CEPT'],
              stressedIndex: 1,
              isDark: false,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();

        expect(find.text('Mic permission needed • Tap to retry'), findsOneWidget);
      },
    );

    testWidgets(
      'cancels active STT session cleanly when targetWord changes',
      (tester) async {
        when(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: any(named: 'localeId'),
            pauseFor: any(named: 'pauseFor'),
            listenMode: any(named: 'listenMode'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildTestable(
            const FlashcardEchoPronunciation(
              targetWord: 'ACCEPT',
              syllables: ['AC', 'CEPT'],
              stressedIndex: 1,
              isDark: false,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();
        expect(find.text('Listening... Say "ACCEPT"'), findsOneWidget);

        await tester.pumpWidget(
          buildTestable(
            const FlashcardEchoPronunciation(
              targetWord: 'REFUSE',
              syllables: ['RE', 'FUSE'],
              stressedIndex: 1,
              isDark: false,
            ),
          ),
        );
        await tester.pump();

        verify(() => mockSpeech.cancel()).called(1);
        expect(find.text('Practice Speaking'), findsOneWidget);
      },
    );

    testWidgets(
      'interruptSignal cancels active STT cleanly without showing an error',
      (tester) async {
        final interruptSignal = ValueNotifier<int>(0);
        addTearDown(interruptSignal.dispose);

        when(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: any(named: 'localeId'),
            pauseFor: any(named: 'pauseFor'),
            listenMode: any(named: 'listenMode'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildTestable(
            FlashcardEchoPronunciation(
              targetWord: 'PROTECT',
              syllables: const ['PRO', 'TECT'],
              stressedIndex: 1,
              isDark: false,
              interruptSignal: interruptSignal,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();
        expect(find.text('Listening... Say "PROTECT"'), findsOneWidget);

        interruptSignal.value++;
        await tester.pump();

        verify(() => mockSpeech.cancel()).called(1);
        expect(find.text('Practice Speaking'), findsOneWidget);
        expect(find.textContaining('No speech detected'), findsNothing);
      },
    );

    testWidgets(
      'post-speech settle timer auto-stops after partial speech and evaluates final result',
      (tester) async {
        SpeechResultCallback? capturedOnResult;

        when(
          () => mockSpeech.listen(
            onResult: any(named: 'onResult'),
            onDone: any(named: 'onDone'),
            onSoundLevelChange: any(named: 'onSoundLevelChange'),
            localeId: any(named: 'localeId'),
            pauseFor: any(named: 'pauseFor'),
            listenMode: any(named: 'listenMode'),
          ),
        ).thenAnswer((invocation) async {
          capturedOnResult =
              invocation.namedArguments[#onResult] as SpeechResultCallback?;
        });

        await tester.pumpWidget(
          buildTestable(
            const FlashcardEchoPronunciation(
              targetWord: 'ACCEPT',
              syllables: ['AC', 'CEPT'],
              stressedIndex: 1,
              isDark: false,
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Practice Speaking'));
        await tester.pump();

        // Incomplete partial arrives before final word settles
        capturedOnResult?.call(['ah'], false);
        await tester.pump();
        expect(find.text('Heard "ah"...'), findsOneWidget);

        // After 1.8s of silence following partial speech, auto-finalizes via stop()
        await tester.pump(const Duration(milliseconds: 1850));
        expect(find.text('Checking pronunciation...'), findsOneWidget);
        verify(() => mockSpeech.stop()).called(1);

        // Final corrected result arrives within 2.3s finalize window
        capturedOnResult?.call(['accept'], true);
        await tester.pump();
        expect(find.text('Pronunciation Verified ✓'), findsOneWidget);
      },
    );
  });
}

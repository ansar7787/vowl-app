import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TtsVoicePreset', () {
    test('fromId returns matching preset or fallback', () {
      expect(
        TtsVoicePreset.fromId('friendly_teacher'),
        equals(TtsVoicePreset.friendlyTeacher),
      );
      expect(
        TtsVoicePreset.fromId('clear_guide'),
        equals(TtsVoicePreset.clearGuide),
      );
      expect(
        TtsVoicePreset.fromId('british_accent'),
        equals(TtsVoicePreset.britishAccent),
      );
      expect(
        TtsVoicePreset.fromId('australian_accent'),
        equals(TtsVoicePreset.australianAccent),
      );
      expect(
        TtsVoicePreset.fromId('indian_english'),
        equals(TtsVoicePreset.indianEnglish),
      );
      expect(
        TtsVoicePreset.fromId('system_default'),
        equals(TtsVoicePreset.systemDefault),
      );
      expect(
        TtsVoicePreset.fromId('unknown_id'),
        equals(TtsVoicePreset.clearGuide),
      );
      expect(TtsVoicePreset.fromId(null), equals(TtsVoicePreset.clearGuide));
    });

    test('all built-in accent and style voice presets are free', () {
      expect(TtsVoicePreset.friendlyTeacher.isPremium, isFalse);
      expect(TtsVoicePreset.clearGuide.isPremium, isFalse);
      expect(TtsVoicePreset.systemDefault.isPremium, isFalse);
      expect(TtsVoicePreset.britishAccent.isPremium, isFalse);
      expect(TtsVoicePreset.australianAccent.isPremium, isFalse);
      expect(TtsVoicePreset.indianEnglish.isPremium, isFalse);
    });

    test(
      'getSampleSentence returns non-empty friendly text for all presets',
      () {
        for (final preset in TtsVoicePreset.values) {
          final sample = TtsVoiceHelper.getSampleSentence(preset);
          expect(sample, isNotEmpty);
          expect(sample.contains('Hello'), isTrue);
        }
      },
    );
  });

  group('TtsVoiceHelper persistence', () {
    test(
      'savePreset and getSavedPreset round-trip via SharedPreferences',
      () async {
        SharedPreferences.setMockInitialValues({});

        // Defaults to clearGuide when not set
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.clearGuide),
        );

        // Save clearGuide
        await TtsVoiceHelper.savePreset(TtsVoicePreset.clearGuide);
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.clearGuide),
        );

        // Save australianAccent
        await TtsVoiceHelper.savePreset(TtsVoicePreset.australianAccent);
        expect(
          await TtsVoiceHelper.getSavedPreset(),
          equals(TtsVoicePreset.australianAccent),
        );
      },
    );

    test('resolveLocaleForPreset returns expected language tags and respects explicitLocale', () {
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.britishAccent),
        'en-GB',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.australianAccent),
        'en-AU',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.indianEnglish),
        'en-IN',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.clearGuide),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.friendlyTeacher),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.systemDefault),
        'en-US',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.britishAccent, 'es-ES'),
        'es-ES',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.indianEnglish, 'ar'),
        'ar-SA',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.indianEnglish, 'en'),
        'en-IN',
      );
      expect(
        TtsVoiceHelper.resolveLocaleForPreset(TtsVoicePreset.britishAccent, 'ar_EG'),
        'ar-EG',
      );
    });

    test('canonicalNonEnglishLocale normalizes non-English UI/ML Kit tags', () {
      expect(TtsVoiceHelper.canonicalNonEnglishLocale('hi'), 'hi-IN');
      expect(TtsVoiceHelper.canonicalNonEnglishLocale('ar'), 'ar-SA');
      expect(TtsVoiceHelper.canonicalNonEnglishLocale('pt_BR'), 'pt-BR');
      expect(TtsVoiceHelper.canonicalNonEnglishLocale('en'), isNull);
      expect(TtsVoiceHelper.canonicalNonEnglishLocale(''), isNull);
    });
  });

  group('TtsVoiceHelper.resolveVoice deterministic resolution', () {
    const androidVoicePool = [
      {'name': 'en-us-x-sfg-network', 'locale': 'en-US'},
      {'name': 'en-us-female-1', 'locale': 'en-US'},
      {'name': 'en-us-x-iol-local', 'locale': 'en-US'},
      {'name': 'en-us-x-sfg-local', 'locale': 'en-US'},
      {'name': 'en-gb-x-rjs-local', 'locale': 'en-GB'},
      {'name': 'en-au-x-karen-local', 'locale': 'en-AU'},
      {'name': 'en-in-x-ena-local', 'locale': 'en-IN'},
      {'name': 'ar-xa-x-arz-network', 'locale': 'ar-XA'},
      {'name': 'ar-xa-x-ard-local', 'locale': 'ar-XA'},
      {'name': 'ar-xa-x-arc-local', 'locale': 'ar-XA'},
      {'name': 'hi-in-x-hie-network', 'locale': 'hi-IN'},
      {'name': 'hi-in-x-hid-local', 'locale': 'hi-IN'},
    ];

    test('English presets stay intact, prefer local offline voices, and clearGuide never matches female token', () {
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.friendlyTeacher,
          'en-US',
        )?['name'],
        equals('en-us-x-sfg-local'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.clearGuide,
          'en-US',
        )?['name'],
        equals('en-us-x-iol-local'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.britishAccent,
          'en-GB',
        )?['name'],
        equals('en-gb-x-rjs-local'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.australianAccent,
          'en-AU',
        )?['name'],
        equals('en-au-x-karen-local'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.indianEnglish,
          'en-IN',
        )?['name'],
        equals('en-in-x-ena-local'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.systemDefault,
          'en-US',
        ),
        isNull,
      );
    });

    test('regional accents never get hijacked by US local voices even when regional voices are network-backed', () {
      const realAndroidHybridPool = [
        {'name': 'en-us-x-sfg-local', 'locale': 'en-US'},
        {'name': 'en-us-x-iol-local', 'locale': 'en-US'},
        {'name': 'en-gb-x-rjs-network', 'locale': 'en-GB'},
        {'name': 'en-au-x-aub-network', 'locale': 'en-AU'},
        {'name': 'en-in-x-end-network', 'locale': 'en-IN'},
        {'name': 'en-in-x-ena-network', 'locale': 'en-IN'},
      ];

      expect(
        TtsVoiceHelper.resolveVoice(
          realAndroidHybridPool,
          TtsVoicePreset.indianEnglish,
          'en-IN',
        )?['name'],
        equals('en-in-x-end-network'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          realAndroidHybridPool,
          TtsVoicePreset.australianAccent,
          'en-AU',
        )?['name'],
        equals('en-au-x-aub-network'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          realAndroidHybridPool,
          TtsVoicePreset.britishAccent,
          'en-GB',
        )?['name'],
        equals('en-gb-x-rjs-network'),
      );
      // Missing regional pack returns null so OS resolves setLanguage('en-IN') natively
      const usOnlyPool = [
        {'name': 'en-us-x-sfg-local', 'locale': 'en-US'},
        {'name': 'en-us-x-iol-local', 'locale': 'en-US'},
      ];
      expect(
        TtsVoiceHelper.resolveVoice(
          usOnlyPool,
          TtsVoicePreset.indianEnglish,
          'en-IN',
        ),
        isNull,
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          usOnlyPool,
          TtsVoicePreset.australianAccent,
          'en-AU',
        ),
        isNull,
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          usOnlyPool,
          TtsVoicePreset.britishAccent,
          'en-GB',
        ),
        isNull,
      );
      // Explicit regional locale override (e.g. 'en-IN') under a US preset stays in region
      expect(
        TtsVoiceHelper.resolveVoice(
          realAndroidHybridPool,
          TtsVoicePreset.clearGuide,
          'en-IN',
        )?['name'],
        equals('en-in-x-end-network'),
      );
      // Script-tagged BCP-47 tags like en-Latn-IN still resolve region 'in'
      const scriptTaggedPool = [
        {'name': 'en-us-x-sfg-local', 'locale': 'en-US'},
        {'name': 'en-in-x-end-local', 'locale': 'en-Latn-IN'},
      ];
      expect(
        TtsVoiceHelper.resolveVoice(
          scriptTaggedPool,
          TtsVoicePreset.indianEnglish,
          'en-IN',
        )?['name'],
        equals('en-in-x-end-local'),
      );
    });

    test('Arabic avoids network voices and locks deterministically across presets', () {
      for (final preset in [
        TtsVoicePreset.indianEnglish,
        TtsVoicePreset.britishAccent,
        TtsVoicePreset.clearGuide,
        TtsVoicePreset.friendlyTeacher,
      ]) {
        expect(
          TtsVoiceHelper.resolveVoice(androidVoicePool, preset, 'ar-SA')?['name'],
          equals('ar-xa-x-arc-local'),
        );
      }

      // Shuffled order produces identical deterministic result
      final reversedPool = androidVoicePool.reversed.toList();
      expect(
        TtsVoiceHelper.resolveVoice(
          reversedPool,
          TtsVoicePreset.indianEnglish,
          'ar-SA',
        )?['name'],
        equals('ar-xa-x-arc-local'),
      );
    });

    test('Hindi skips network voices and picks consistent local voice', () {
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.indianEnglish,
          'hi-IN',
        )?['name'],
        equals('hi-in-x-hid-local'),
      );
    });

    test('Named iOS voices support gentle teacher/guide style on Arabic without affecting accents', () {
      const iosArabicVoices = [
        {'name': 'Tarik (Compact)', 'locale': 'ar-SA'},
        {'name': 'Maged', 'locale': 'ar-SA'},
        {'name': 'Laila', 'locale': 'ar-SA'},
      ];

      expect(
        TtsVoiceHelper.resolveVoice(
          iosArabicVoices,
          TtsVoicePreset.clearGuide,
          'ar-SA',
        )?['name'],
        equals('Maged'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          iosArabicVoices,
          TtsVoicePreset.friendlyTeacher,
          'ar-SA',
        )?['name'],
        equals('Laila'),
      );
      expect(
        TtsVoiceHelper.resolveVoice(
          iosArabicVoices,
          TtsVoicePreset.indianEnglish,
          'ar-SA',
        )?['name'],
        equals('Laila'),
      );
    });

    test('returns null when no matching locale voice exists', () {
      expect(
        TtsVoiceHelper.resolveVoice(
          androidVoicePool,
          TtsVoicePreset.indianEnglish,
          'ja-JP',
        ),
        isNull,
      );
    });
  });

  group('Pro Voice Studio speed & slow practice mode', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TtsVoiceHelper.invalidateVoiceStudioCache();
    });

    test('persists, clamps, and enforces Pro gating on speed and slow mode', () async {
      // Defaults to 1.0x and slow mode off
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(1.0),
      );
      expect(await TtsVoiceHelper.isSlowPracticeMode(isPremium: true), isFalse);

      // Save speed above range clamps to max 1.5
      await TtsVoiceHelper.saveSpeedMultiplier(2.2);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(1.5),
      );

      // Save speed below range clamps to min 0.5
      await TtsVoiceHelper.saveSpeedMultiplier(0.2);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(0.5),
      );

      // Free users always resolve back to 1.0x and slow mode false
      await TtsVoiceHelper.saveSpeedMultiplier(1.25);
      await TtsVoiceHelper.saveSlowPracticeMode(true);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: false),
        equals(1.0),
      );
      expect(
        await TtsVoiceHelper.isSlowPracticeMode(isPremium: false),
        isFalse,
      );
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: false),
        equals(1.0),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: false),
        closeTo(TtsVoiceHelper.defaultSpeechRate, 0.0001),
      );
      expect(
        TtsVoiceHelper.scaleExplicitRate(0.4, isPremium: false),
        equals(0.4),
      );

      // Pro with slow mode active resolves to 0.65x clarity pace
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: true),
        equals(TtsVoiceHelper.slowPracticeMultiplier),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: true),
        closeTo(0.44 * 0.65, 0.001),
      );
      expect(
        TtsVoiceHelper.scaleExplicitRate(0.4, isPremium: true),
        closeTo(0.4 * 0.65, 0.001),
      );

      // Turning slow mode off restores custom 1.25x speed
      await TtsVoiceHelper.saveSlowPracticeMode(false);
      expect(
        TtsVoiceHelper.getEffectiveSpeedMultiplier(isPremium: true),
        equals(1.25),
      );
      expect(
        TtsVoiceHelper.resolveEffectiveRate(isPremium: true),
        closeTo(0.44 * 1.25, 0.001),
      );
    });
  });
}

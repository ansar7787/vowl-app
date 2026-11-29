import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/data/models/user_model.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;

  setUpAll(() {
    registerFallbackValue(const AuthUpdateUserPreferencesRequested());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await WelcomeSetupService.resetSetup();

    mockAuthBloc = MockAuthBloc();
    if (di.sl.isRegistered<AuthBloc>()) {
      await di.sl.unregister<AuthBloc>();
    }
    di.sl.registerSingleton<AuthBloc>(mockAuthBloc);
  });

  tearDown(() async {
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await WelcomeSetupService.resetSetup();
    if (di.sl.isRegistered<AuthBloc>()) {
      await di.sl.unregister<AuthBloc>();
    }
  });

  group('UserModel preference serialization', () {
    test('round-trips appLocale, translationTargetLang, ttsVoicePreset, and hasCompletedWelcomeSetup', () {
      const model = UserModel(
        id: 'u1',
        email: 'learner@vowl.app',
        appLocale: 'hi',
        translationTargetLang: 'es',
        ttsVoicePreset: 'indian_english',
        hasCompletedWelcomeSetup: true,
        dailyXpHistory: {},
      );

      final map = model.toMap();
      final decoded = UserModel.fromMap(map, 'u1');

      expect(decoded.appLocale, 'hi');
      expect(decoded.translationTargetLang, 'es');
      expect(decoded.ttsVoicePreset, 'indian_english');
      expect(decoded.hasCompletedWelcomeSetup, isTrue);
    });

    test('defaults missing legacy Firestore preference keys safely', () {
      final decoded = UserModel.fromMap(const {
        'id': 'legacy-1',
        'email': 'legacy@vowl.app',
      }, 'legacy-1');

      expect(decoded.appLocale, isNull);
      expect(decoded.translationTargetLang, isNull);
      expect(decoded.ttsVoicePreset, isNull);
      expect(decoded.hasCompletedWelcomeSetup, isFalse);
    });
  });

  group('UserPreferencesSync', () {
    test('restoreFromUser restores preferences and setup flag without triggering remote writes', () async {
      const user = UserEntity(
        id: 'u1',
        email: 'aria@vowl.app',
        appLocale: 'hi',
        translationTargetLang: 'es',
        ttsVoicePreset: 'indian_english',
        hasCompletedWelcomeSetup: true,
      );

      await UserPreferencesSync.restoreFromUser(user);

      final prefs = await SharedPreferences.getInstance();
      expect(WelcomeSetupService.isCompletedCached, isTrue);
      expect(WelcomeSetupService.isPendingCached, isFalse);
      expect(prefs.getString('vowl_app_locale'), 'hi');
      expect(prefs.getString('translation_target_lang'), 'es');
      expect(await TtsVoiceHelper.getSavedPreset(), TtsVoicePreset.indianEnglish);
      expect(
        FeatureBadgeService.isNewCached(FeatureBadgeService.translationLanguage),
        isFalse,
      );
      expect(
        FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset),
        isFalse,
      );
      expect(VoiceDiscoveryService.hasSeenCached, isTrue);
      verifyNever(() => mockAuthBloc.add(any()));
    });

    test('syncIncrementalChange skips while setup is incomplete and dispatches after completion', () {
      when(() => mockAuthBloc.state).thenReturn(
        AuthState.authenticated(
          const UserEntity(
            id: 'u1',
            email: 'aria@vowl.app',
            hasCompletedWelcomeSetup: false,
          ),
        ),
      );

      UserPreferencesSync.syncIncrementalChange(ttsVoicePreset: 'british_accent');
      verifyNever(() => mockAuthBloc.add(any()));

      when(() => mockAuthBloc.state).thenReturn(
        AuthState.authenticated(
          const UserEntity(
            id: 'u1',
            email: 'aria@vowl.app',
            hasCompletedWelcomeSetup: true,
          ),
        ),
      );

      UserPreferencesSync.syncIncrementalChange(ttsVoicePreset: 'british_accent');
      verify(
        () => mockAuthBloc.add(
          const AuthUpdateUserPreferencesRequested(
            ttsVoicePreset: 'british_accent',
          ),
        ),
      ).called(1);
    });

    test('syncCompletedSetup dispatches single batched setup completion event', () {
      when(() => mockAuthBloc.state).thenReturn(
        AuthState.authenticated(
          const UserEntity(
            id: 'u1',
            email: 'aria@vowl.app',
            hasCompletedWelcomeSetup: false,
          ),
        ),
      );

      UserPreferencesSync.syncCompletedSetup(
        appLocale: 'hi',
        translationTargetLang: 'hi',
        ttsVoicePreset: 'indian_english',
      );

      verify(
        () => mockAuthBloc.add(
          const AuthUpdateUserPreferencesRequested(
            appLocale: 'hi',
            translationTargetLang: 'hi',
            ttsVoicePreset: 'indian_english',
            hasCompletedWelcomeSetup: true,
          ),
        ),
      ).called(1);
    });
  });
}

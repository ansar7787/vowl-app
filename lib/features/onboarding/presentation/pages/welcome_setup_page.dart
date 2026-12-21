import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/features/onboarding/presentation/helpers/welcome_setup_helper.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/welcome_setup_body.dart';
import 'package:vowl/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

/// Clean-White Swiss Bento `/welcome-setup` page.
class WelcomeSetupPage extends StatefulWidget {
  final String userName;
  final bool isReturningUser;

  const WelcomeSetupPage({
    super.key,
    this.userName = 'Traveler',
    this.isReturningUser = false,
  });

  @override
  State<WelcomeSetupPage> createState() => _WelcomeSetupPageState();
}

class _WelcomeSetupPageState extends State<WelcomeSetupPage> {
  String? _translationLangName;
  TtsVoicePreset _voicePreset = TtsVoicePreset.clearGuide;
  bool _isPlayingVoice = false;
  int _voiceTestToken = 0;
  bool _isContinuing = false;
  final TextEditingController _nicknameController = TextEditingController();
  final FocusNode _nicknameFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WelcomeSetupService.markPending();
    final existingNick = PreAuthOnboardingCache.userNicknameCached;
    if (existingNick != null && existingNick.isNotEmpty) {
      _nicknameController.text = existingNick;
    } else if (widget.userName.trim().isNotEmpty &&
        widget.userName.trim().toLowerCase() != 'traveler' &&
        widget.userName.trim().toLowerCase() != 'learner') {
      _nicknameController.text = widget.userName.trim();
    }
    _initPreferences();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _nicknameFocus.dispose();
    _voiceTestToken++;
    WelcomeSetupHelper.stopActiveVoice();
    super.dispose();
  }

  Future<void> _initPreferences() async {
    await WelcomeSetupHelper.autoDetectAppLocaleIfUnset();
    final results = await Future.wait([
      WelcomeSetupHelper.loadTranslationLanguage(),
      TtsVoiceHelper.getSavedPreset().catchError((_) => TtsVoicePreset.clearGuide),
    ]);
    if (!mounted) return;
    final loadedLang = results[0] as String?;
    final loadedPreset = results[1] as TtsVoicePreset;
    setState(() {
      _translationLangName = loadedLang;
      _voicePreset = loadedPreset;
    });
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(preset: loadedPreset));
    }
  }

  Future<void> _openAppLanguagePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    WelcomeSetupHelper.triggerLightHaptic();
    await LanguagePickerSheet.show(context);
  }

  Future<void> _openTranslationLanguagePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    WelcomeSetupHelper.triggerLightHaptic();
    final picked = await LanguageSelectionBottomSheet.show(
      context,
      currentLanguage: _translationLangName,
    );
    if (picked != null && picked.isNotEmpty) {
      await FeatureBadgeService.markSeen(
        FeatureBadgeService.translationLanguage,
      );
    }
    final refreshed = await WelcomeSetupHelper.loadTranslationLanguage();
    if (mounted) setState(() => _translationLangName = refreshed);
  }

  Future<void> _openPronunciationVoicePicker() async {
    FocusManager.instance.primaryFocus?.unfocus();
    WelcomeSetupHelper.triggerLightHaptic();
    if (_isPlayingVoice) {
      _voiceTestToken++;
      await WelcomeSetupHelper.stopActiveVoice();
      if (mounted) setState(() => _isPlayingVoice = false);
    }
    if (!mounted) return;
    final picked = await TtsVoiceSelectionBottomSheet.show(
      context,
      currentPreset: _voicePreset,
      showUpgradePaywall: false,
    );
    await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
    await VoiceDiscoveryService.markSeen();
    if (!mounted) return;
    final resolved = picked ?? await TtsVoiceHelper.getSavedPreset();
    if (!mounted) return;
    setState(() => _voicePreset = resolved);
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(preset: resolved));
    }
  }

  Future<void> _testPronunciationVoice() async {
    WelcomeSetupHelper.triggerLightHaptic();
    if (_isPlayingVoice) {
      _voiceTestToken++;
      await WelcomeSetupHelper.stopActiveVoice();
      if (mounted) setState(() => _isPlayingVoice = false);
      return;
    }
    final token = ++_voiceTestToken;
    setState(() => _isPlayingVoice = true);
    try {
      final tts = di.sl.isRegistered<TtsService>()
          ? di.sl<TtsService>()
          : TtsService();
      await tts.previewPreset(
        _voicePreset,
        onDone: () {
          if (mounted && _voiceTestToken == token) {
            setState(() => _isPlayingVoice = false);
          }
        },
        onError: (_) {
          if (mounted && _voiceTestToken == token) {
            setState(() => _isPlayingVoice = false);
          }
        },
      );
    } catch (_) {
      if (mounted && _voiceTestToken == token) {
        setState(() => _isPlayingVoice = false);
      }
    }
  }

  Future<void> _finishSetup() async {
    if (_isContinuing) return;
    _isContinuing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    _voiceTestToken++;
    if (_isPlayingVoice) await WelcomeSetupHelper.stopActiveVoice();

    final resolvedName = await WelcomeSetupHelper.persistAndPrewarm(
      rawNickname: _nicknameController.text,
      fallbackUserName: widget.userName,
      translationLangName: _translationLangName,
      voicePreset: _voicePreset,
    );
    if (!mounted) return;
    if (WelcomeSetupHelper.shouldSkipHatchingForReturningUser(
      widget.isReturningUser,
    )) {
      context.go(AppRouter.homeRoute);
      return;
    }
    context.go(
      '${AppRouter.eggChallengeRoute}?name=${Uri.encodeComponent(resolvedName)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final localeService = WelcomeSetupHelper.localeService;
    if (localeService != null) {
      return ListenableBuilder(
        listenable: localeService,
        builder: (context, _) => _buildScaffold(context, localeService),
      );
    }
    return _buildScaffold(context, null);
  }

  Widget _buildScaffold(BuildContext context, LocaleService? localeService) {
    final returning = WelcomeSetupHelper.shouldSkipHatchingForReturningUser(
      widget.isReturningUser,
    );
    final isAuthed = WelcomeSetupHelper.isAuthenticated(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !isAuthed) context.go(AppRouter.onboardingRoute);
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          resizeToAvoidBottomInset: false,
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: SafeArea(
              child: Column(
                children: [
                  if (!returning && !isAuthed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: const PreHomeStepHeader(currentStep: 1),
                        ),
                      ),
                    ),
                  Expanded(
                    child: WelcomeSetupBody(
                      nicknameController: _nicknameController,
                      nicknameFocus: _nicknameFocus,
                      returning: returning,
                      currentLocaleCode:
                          localeService?.currentLocale.languageCode ?? 'en',
                      translationLangName: _translationLangName,
                      voicePreset: _voicePreset,
                      isPlayingVoice: _isPlayingVoice,
                      onOpenAppLanguage: _openAppLanguagePicker,
                      onOpenTranslationLanguage: _openTranslationLanguagePicker,
                      onOpenVoicePicker: _openPronunciationVoicePicker,
                      onTestVoice: _testPronunciationVoice,
                      onContinue: _finishSetup,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/translation/presentation/bloc/translation_bloc.dart';
import 'package:vowl/features/translation/presentation/helpers/translate_actions_helper.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_header_bar.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_io_cards.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_language_pair_bar.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_locked_banner.dart';

/// Clean-White Swiss Bento `/translate` screen: fast offline/online text &
/// voice translation with instant non-blocking back navigation.
class TranslateScreen extends StatefulWidget {
  const TranslateScreen({super.key});

  @override
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<bool> _isFocused = ValueNotifier(false);
  final ValueNotifier<bool> _isSourceSpeaking = ValueNotifier(false);
  final ValueNotifier<bool> _isTargetSpeaking = ValueNotifier(false);
  final ValueNotifier<bool> _isListening = ValueNotifier(false);

  double _swapTurns = 0.0;
  Timer? _debounce;
  static const int _maxCharacters = 600;

  @override
  void initState() {
    super.initState();
    context.read<TranslationBloc>().add(TranslationInitRequested());
    _focusNode.addListener(() => _isFocused.value = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    TranslateActionsHelper.stopAudioAndSpeech();
    _inputController.dispose();
    _focusNode.dispose();
    _isFocused.dispose();
    _isSourceSpeaking.dispose();
    _isTargetSpeaking.dispose();
    _isListening.dispose();
    super.dispose();
  }

  void _onInputChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;
      context.read<TranslationBloc>().add(
        TranslationTextChanged(text, isPremium: isPremium),
      );
    });
  }

  void _triggerImmediate() {
    _debounce?.cancel();
    final isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;
    context.read<TranslationBloc>().add(
      TranslationTextChanged(_inputController.text, isPremium: isPremium, immediate: true),
    );
    TranslateActionsHelper.hapticLight();
  }

  void _swapLanguages(bool isPremium) {
    _focusNode.unfocus();
    TranslateActionsHelper.hapticLight();
    if (_isListening.value && di.sl.isRegistered<SpeechService>()) {
      di.sl<SpeechService>().stop();
      _isListening.value = false;
    }
    setState(() => _swapTurns += 0.5);
    final bloc = context.read<TranslationBloc>();
    final nextInput = bloc.state.translatedText;
    _inputController.text = nextInput;
    _inputController.selection = TextSelection.collapsed(offset: nextInput.length);
    bloc.add(TranslationSwapLanguages(isPremium: isPremium));
  }

  Future<void> _openLanguageSheet({
    required bool isSource,
    required TranslationState state,
  }) =>
      LanguageSelectionBottomSheet.show(
        context,
        isSource: isSource,
        currentLanguage: isSource ? state.currentSourceLanguage : state.currentTargetLanguage,
        downloadedLanguages: state.downloadedLanguages,
      );

  void _watchAdForQuota() {
    if (!di.sl.isRegistered<AdService>()) return;
    di.sl<AdService>().showRewardedAd(
      context: context,
      isPremium: false,
      onUserEarnedReward: (_) {
        if (mounted) context.read<TranslationBloc>().add(TranslationAdWatched());
      },
      onDismissed: () {},
    );
  }

  void _leaveScreen() {
    FocusScope.of(context).unfocus();
    if (di.sl.isRegistered<TtsService>()) di.sl<TtsService>().stop();
    if (di.sl.isRegistered<SpeechService>()) di.sl<SpeechService>().stop();
    TranslateActionsHelper.hapticLight();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.homeRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = context.watch<AuthBloc>().state.user?.isPremium ?? false;

    return BlocConsumer<TranslationBloc, TranslationState>(
      listener: (context, state) {
        if (state.sourceText != _inputController.text && !_focusNode.hasFocus) {
          _inputController.text = state.sourceText;
          _inputController.selection = TextSelection.collapsed(offset: state.sourceText.length);
        }
      },
      builder: (context, state) {
        return ListenableBuilder(
          listenable: Listenable.merge([_inputController, _isFocused, _isListening, _isSourceSpeaking, _isTargetSpeaking]),
          builder: (context, _) {
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.translucent,
                child: Scaffold(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  body: SafeArea(
                    child: Column(
                      children: [
                        TranslateHeaderBar(
                          isPremium: isPremium,
                          freeRemaining: state.freeTranslationsRemaining,
                          onBack: _leaveScreen,
                          onOpenPacks: () => _openLanguageSheet(isSource: false, state: state),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 480),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    TranslateLanguagePairBar(
                                      sourceLanguage: state.currentSourceLanguage,
                                      targetLanguage: state.currentTargetLanguage,
                                      downloadedLanguages: state.downloadedLanguages,
                                      swapTurns: _swapTurns,
                                      onPickSource: () => _openLanguageSheet(isSource: true, state: state),
                                      onSwap: () => _swapLanguages(isPremium),
                                      onPickTarget: () => _openLanguageSheet(isSource: false, state: state),
                                    ),
                                    const SizedBox(height: 14),
                                    TranslateIoCards(
                                      controller: _inputController,
                                      focusNode: _focusNode,
                                      sourceLanguage: state.currentSourceLanguage,
                                      targetLanguage: state.currentTargetLanguage,
                                      translatedText: state.translatedText,
                                      errorMessage: state.errorMessage,
                                      isFocused: _isFocused.value,
                                      isTranslating: state.isTranslating,
                                      isListening: _isListening.value,
                                      isSourceSpeaking: _isSourceSpeaking.value,
                                      isTargetSpeaking: _isTargetSpeaking.value,
                                      maxCharacters: _maxCharacters,
                                      onChanged: _onInputChanged,
                                      onSubmit: _triggerImmediate,
                                      onPaste: () => TranslateActionsHelper.pasteClipboard(
                                        isMounted: () => mounted,
                                        controller: _inputController,
                                        onChanged: _onInputChanged,
                                      ),
                                      onClear: () {
                                        _inputController.clear();
                                        context.read<TranslationBloc>().add(TranslationTextChanged('', isPremium: isPremium));
                                        TranslateActionsHelper.hapticLight();
                                      },
                                      onToggleMic: () => TranslateActionsHelper.toggleMic(
                                        isMounted: () => mounted,
                                        isListening: _isListening,
                                        inputController: _inputController,
                                        focusNode: _focusNode,
                                        sourceLang: state.currentSourceLanguage,
                                        onPartialResult: _onInputChanged,
                                        onFinalResult: _triggerImmediate,
                                      ),
                                      onSpeakSource: () => TranslateActionsHelper.speakText(
                                        isMounted: () => mounted,
                                        text: _inputController.text,
                                        languageName: state.currentSourceLanguage,
                                        activeFlag: _isSourceSpeaking,
                                        otherFlag: _isTargetSpeaking,
                                      ),
                                      onSpeakTarget: () => TranslateActionsHelper.speakText(
                                        isMounted: () => mounted,
                                        text: state.translatedText,
                                        languageName: state.currentTargetLanguage ?? 'English',
                                        activeFlag: _isTargetSpeaking,
                                        otherFlag: _isSourceSpeaking,
                                      ),
                                      onCopyOutput: () => TranslateActionsHelper.copyTranslation(context, state.translatedText),
                                    ),
                                    if (!isPremium && state.isLimitReached) ...[
                                      const SizedBox(height: 14),
                                      TranslateLockedBanner(
                                        onWatchAd: _watchAdForQuota,
                                        onGoPremium: () => context.push(AppRouter.premiumRoute),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_swiss_cta.dart';
import 'package:vowl/features/onboarding/presentation/widgets/welcome_setup_widgets.dart';
import 'package:vowl/features/onboarding/presentation/widgets/welcome_voice_test_pill.dart';

/// Main vertically balanced Clean-White Swiss Bento body for [WelcomeSetupPage].
class WelcomeSetupBody extends StatelessWidget {
  final TextEditingController nicknameController;
  final FocusNode nicknameFocus;
  final bool returning;
  final String currentLocaleCode;
  final String? translationLangName;
  final TtsVoicePreset voicePreset;
  final bool isPlayingVoice;
  final VoidCallback onOpenAppLanguage;
  final VoidCallback onOpenTranslationLanguage;
  final VoidCallback onOpenVoicePicker;
  final VoidCallback onTestVoice;
  final VoidCallback onContinue;

  const WelcomeSetupBody({
    super.key,
    required this.nicknameController,
    required this.nicknameFocus,
    required this.returning,
    required this.currentLocaleCode,
    required this.translationLangName,
    required this.voicePreset,
    required this.isPlayingVoice,
    required this.onOpenAppLanguage,
    required this.onOpenTranslationLanguage,
    required this.onOpenVoicePicker,
    required this.onTestVoice,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final localeInfo = LocaleService.supportedLocales.firstWhere(
      (l) => l.locale.languageCode == currentLocaleCode,
      orElse: () => LocaleService.supportedLocales.first,
    );
    final translationDisplay =
        (translationLangName != null && translationLangName!.isNotEmpty)
        ? '${TranslationService.getFlag(translationLangName!)} $translationLangName'
        : context.tr(
            'welcome_setup.translation_not_selected',
            fallback: 'Choose Language',
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 28).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          WelcomeSetupHeader(
                            title: context.tr(
                              'welcome_setup.title',
                              fallback: 'Personalize Vowl',
                            ),
                            subtitle: context.tr(
                              'welcome_setup.subtitle',
                              fallback:
                                  'Choose your languages and learning voice.',
                            ),
                          ),
                          if (!returning) ...[
                            const SizedBox(height: 20),
                            Semantics(
                              label: context.tr(
                                'welcome_setup.nickname_hint',
                                fallback: 'Your nickname (optional)',
                              ),
                              textField: true,
                              child: TextField(
                                controller: nicknameController,
                                focusNode: nicknameFocus,
                                autocorrect: false,
                                textInputAction: TextInputAction.done,
                                textCapitalization: TextCapitalization.words,
                                keyboardType: TextInputType.name,
                                scrollPadding: const EdgeInsets.only(bottom: 20),
                                autofillHints: const [AutofillHints.givenName],
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r"[\p{L}\s\-']", unicode: true),
                                  ),
                                ],
                                maxLength: 20,
                                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                                buildCounter: (
                                  context, {
                                  required currentLength,
                                  required isFocused,
                                  maxLength,
                                }) => null,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                                decoration: buildAuthDecoration(
                                  context: context,
                                  contrastColor: tokens.textPrimary,
                                  hint: context.tr(
                                    'welcome_setup.nickname_hint',
                                    fallback: 'Your nickname (optional)',
                                  ),
                                  prefixIcon: Icons.person_outline_rounded,
                                  suffixIcon: ListenableBuilder(
                                    listenable: Listenable.merge([
                                      nicknameController,
                                      nicknameFocus,
                                    ]),
                                    builder: (context, _) {
                                      final count = nicknameController.text.characters.length;
                                      final isAtCap = count >= 20;
                                      final indigo = context.isDark
                                          ? AppColors.indigo400
                                          : AppColors.indigo600;
                                      final countColor = isAtCap
                                          ? tokens.warning
                                          : (nicknameFocus.hasFocus
                                                ? indigo
                                                : tokens.textTertiary);
                                      return Padding(
                                        padding: const EdgeInsetsDirectional.only(end: 12),
                                        child: Center(
                                          widthFactor: 1.0,
                                          child: Text(
                                            '$count/20',
                                            style: textTheme.labelSmall?.copyWith(
                                              color: countColor,
                                              fontWeight: isAtCap
                                                  ? FontWeight.w800
                                                  : FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          WelcomeGroupedPreferencesCard(
                            leftItem: WelcomePreferenceItem(
                              icon: Icons.language_rounded,
                              label: context.tr(
                                'welcome_setup.app_language_label',
                                fallback: 'App Language',
                              ),
                              valueText:
                                  '${localeInfo.flag} ${localeInfo.nativeName}',
                              onTap: onOpenAppLanguage,
                            ),
                            rightItem: WelcomePreferenceItem(
                              icon: Icons.g_translate_rounded,
                              label: context.tr(
                                'welcome_setup.translation_short',
                                fallback: 'Translation',
                              ),
                              valueText: translationDisplay,
                              onTap: onOpenTranslationLanguage,
                            ),
                            bottomItem: WelcomePreferenceItem(
                              icon: Icons.record_voice_over_rounded,
                              label: context.tr(
                                'welcome_setup.voice_label',
                                fallback: 'Pronunciation Voice',
                              ),
                              valueText: voicePreset.title,
                              onTap: onOpenVoicePicker,
                              trailingAction: WelcomeVoiceTestPill(
                                isPlaying: isPlayingVoice,
                                testLabel: context.tr(
                                  'welcome_setup.voice_test',
                                  fallback: 'Test',
                                ),
                                playingLabel: context.tr(
                                  'welcome_setup.voice_playing',
                                  fallback: 'Playing',
                                ),
                                onTap: onTestVoice,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OnboardingSwissButton(
                          label: returning
                              ? context.tr(
                                  'welcome_setup.start_learning',
                                  fallback: 'Start Learning!',
                                )
                              : context.tr(
                                  'onboarding.continue',
                                  fallback: 'Continue',
                                ),
                          onTap: onContinue,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.tr(
                            'welcome_setup.settings_note',
                            fallback:
                                'You can change any of these in Settings anytime',
                          ),
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

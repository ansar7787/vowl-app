import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Hairline legal consent tile validating Terms of Service & Privacy Policy acceptance.
class SignUpLegalConsentTile extends StatefulWidget {
  final GlobalKey<FormFieldState<bool>> fieldKey;

  const SignUpLegalConsentTile({super.key, required this.fieldKey});

  @override
  State<SignUpLegalConsentTile> createState() => _SignUpLegalConsentTileState();
}

class _SignUpLegalConsentTileState extends State<SignUpLegalConsentTile> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()..onTap = () => _openUrl(AppUrls.termsOfService);
    _privacyRecognizer = TapGestureRecognizer()..onTap = () => _openUrl(AppUrls.privacyPolicy);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return FormField<bool>(
      key: widget.fieldKey,
      initialValue: false,
      validator: (value) {
        if (value != true) {
          return context.tr(
            'auth.legal_consent_required',
            fallback: 'You must agree to the Terms & Privacy Policy',
          );
        }
        return null;
      },
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: state.hasError ? tokens.error : tokens.border,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: state.value ?? false,
                      activeColor: context.isDark ? AppColors.indigo500 : AppColors.indigo600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      onChanged: (checked) => state.didChange(checked ?? false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          height: 1.4,
                        ),
                        children: [
                          TextSpan(
                            text: context.tr(
                              'auth.i_agree_prefix',
                              fallback: 'I agree to the ',
                            ),
                          ),
                          TextSpan(
                            text: context.tr(
                              'auth.terms_of_service',
                              fallback: 'Terms of Service',
                            ),
                            style: TextStyle(
                              color: indigo,
                              fontWeight: FontWeight.w700,
                            ),
                            recognizer: _termsRecognizer,
                          ),
                          TextSpan(
                            text: context.tr(
                              'auth.and_connector',
                              fallback: ' and ',
                            ),
                          ),
                          TextSpan(
                            text: context.tr(
                              'auth.privacy_policy',
                              fallback: 'Privacy Policy',
                            ),
                            style: TextStyle(
                              color: indigo,
                              fontWeight: FontWeight.w700,
                            ),
                            recognizer: _privacyRecognizer,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (state.hasError && state.errorText != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  state.errorText!,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

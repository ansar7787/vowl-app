import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_swiss_cta.dart';

/// Clean-White Swiss Bento 2027 bottom action dock for [OnboardingPage].
class OnboardingBottomDock extends StatelessWidget {
  final bool isLast;
  final VoidCallback onPrimary;
  final VoidCallback onLogin;

  const OnboardingBottomDock({
    super.key,
    required this.isLast,
    required this.onPrimary,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final primaryLabel = isLast
        ? context.tr('onboarding.get_started', fallback: 'Get Started')
        : context.tr('onboarding.continue', fallback: 'Continue');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OnboardingSwissButton(label: primaryLabel, onTap: onPrimary),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: onLogin,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      Text(
                        context.tr(
                          'onboarding.already_have_account',
                          fallback: 'Already have an account?',
                        ),
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      Text(
                        context.tr('onboarding.log_in', fallback: 'Log in'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: indigo,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_swiss_cta.dart';
import 'package:vowl/features/onboarding/presentation/widgets/save_progress_card.dart';

/// Loss-aversion conversion checkpoint rendered immediately after `/hatching`
/// and before account creation (`/signup`), protecting the user's hatched
/// buddy, placement tier, and starter coins in Clean-White Swiss Bento style.
class SaveProgressPage extends StatelessWidget {
  const SaveProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final skillTier = PreAuthOnboardingCache.skillTierCached ?? SkillTier.beginner;
    final mascotId = VowlAssets.resolveMascotKey(
      PreAuthOnboardingCache.matchedMascotIdCached ?? skillTier.matchedMascotId,
    );
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      mascotId,
      customNickname: PreAuthOnboardingCache.buddyNicknameCached,
      context: context,
    );
    final tierLabel = context.tr(
      'tiers.${skillTier.id}',
      fallback: skillTier.displayLabel,
    );
    final starterCoins = PreAuthOnboardingCache.starterCoinsCached > 0
        ? PreAuthOnboardingCache.starterCoinsCached
        : skillTier.starterCoins;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemUiOverlayStyle(isDark: context.isDark),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go(AppRouter.hatchingRoute);
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 40).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SaveProgressVaultCard(
                              mascotId: mascotId,
                              buddyName: buddyName,
                              tierLabel: tierLabel,
                              starterCoins: starterCoins,
                            ),
                            const SizedBox(height: 24),
                            OnboardingSwissButton(
                              label: context.tr(
                                'save_progress.create_profile_cta',
                                fallback: 'Create Free Profile',
                              ),
                              onTap: () => context.go(AppRouter.signupRoute),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: TextButton(
                                onPressed: () => context.go(AppRouter.loginRoute),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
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
                                      context.tr(
                                        'onboarding.log_in',
                                        fallback: 'Log in',
                                      ),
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
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

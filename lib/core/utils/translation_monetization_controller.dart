import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:vowl/core/presentation/widgets/premium_upsell_content.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/premium/presentation/pages/premium_screen.dart';

/// Manages the monetization flow for ML Kit Translations.
///
/// Intercepts a user's request to translate text (hint, explanation, etc.).
/// - If the user is Premium: Translates instantly for free.
/// - If the user is Free: Shows an upsell dialog to watch a Rewarded Ad or upgrade.
///   - On Ad Success: Translates the text.
class TranslationMonetizationController {
  /// Attempts to perform a translation action.
  ///
  /// [onSuccess] is called if the user is Premium, or if they successfully watch an ad.
  /// [onCancel] is called if the user dismisses or cancels without completing the ad.
  static Future<void> attemptTranslation(
    BuildContext context, {
    required VoidCallback onSuccess,
    VoidCallback? onCancel,
    bool? isPremiumOverride,
  }) async {
    var isPremium = isPremiumOverride ?? false;
    if (isPremiumOverride == null) {
      try {
        isPremium = context.read<AuthBloc>().state.user?.isPremium ?? false;
      } catch (_) {}
    }

    if (isPremium) {
      await TtsSpeakerButtonWidget.stopAll();
      onSuccess();
      return;
    }

    // Immediately silence audio before presenting ad/upsell dialog
    await TtsSpeakerButtonWidget.stopAll();

    if (!context.mounted) {
      onCancel?.call();
      return;
    }

    // Show Clean-White Swiss Bento Free User Dialog (Watch Ad or Upgrade)
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final tokens = ctx.tokens;
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: VowlBentoCard(
              borderRadius: 18,
              borderColor: tokens.border,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: InkWell(
                        onTap: () => Navigator.pop(ctx),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: tokens.bentoCompartment,
                            shape: BoxShape.circle,
                            border: Border.all(color: tokens.border),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    PremiumUpsellContent(
                      titleKey: 'translation.premium_upsell',
                      titleFallback: 'Instant Translation',
                      subtitleKey: 'translation.translate_cta',
                      subtitleFallback:
                          'Watch a quick ad to translate this text, or get Premium for unlimited access.',
                      adButtonTextKey: 'translation.watch_ad_button',
                      adButtonTextFallback: 'Watch Ad (1 Translation)',
                      onPremiumTap: () => Navigator.pop(ctx, 'premium'),
                      onAdTap: () => Navigator.pop(ctx, 'ad'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (!context.mounted) {
      onCancel?.call();
      return;
    }

    if (result == 'premium') {
      onCancel?.call();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PremiumScreen()),
      );
    } else if (result == 'ad') {
      final adService = di.sl<AdService>();
      var earned = false;
      var dismissedCalled = false;
      try {
        await adService.showRewardedAd(
          context: context,
          isPremium: isPremium,
          onUserEarnedReward: (RewardItem item) {
            earned = true;
            onSuccess();
          },
          onDismissed: () {
            dismissedCalled = true;
            if (!earned) onCancel?.call();
          },
        );
      } catch (_) {
        if (!earned && !dismissedCalled) onCancel?.call();
      }
    } else {
      onCancel?.call();
    }
  }
}

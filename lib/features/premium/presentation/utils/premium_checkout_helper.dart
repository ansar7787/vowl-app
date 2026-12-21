import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/presentation/widgets/contact_phone_bottom_sheet.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Supported billing gateways in Vowl checkout flows.
enum PaymentMethod { razorpay, googlePlay }

/// Shared Clean-Slate 2027 billing, WCAG contrast, and contact helpers for
/// `PremiumScreen` and `PremiumStoreBottomSheet` (`<= 135` lines).
class PremiumCheckoutHelper {
  const PremiumCheckoutHelper._();

  static Future<bool> hasInternetAccess() async {
    try {
      final internet = di.sl.isRegistered<InternetConnection>()
          ? di.sl<InternetConnection>()
          : InternetConnection();
      return await internet.hasInternetAccess;
    } catch (_) {
      return false;
    }
  }

  /// Resolves cached Razorpay contact number, falls back to Firebase Auth phone,
  /// or prompts via [ContactPhoneBottomSheet]. Returns `null` if user cancelled prompt.
  static Future<String?> resolveOrPromptContact(
    BuildContext context, {
    VoidCallback? onBeforePrompt,
    VoidCallback? onAfterPrompt,
  }) async {
    final prefs = di.sl.isRegistered<SharedPreferences>()
        ? di.sl<SharedPreferences>()
        : await SharedPreferences.getInstance();
    var contact = prefs.getString('user_payment_contact') ?? '';
    if (contact.isEmpty) {
      try {
        contact = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
      } catch (_) {}
    }
    if (contact.isNotEmpty) return contact;
    if (!context.mounted) return null;

    onBeforePrompt?.call();
    final entered = await ContactPhoneBottomSheet.show(context);
    if (entered == null) return null;
    if (entered.isNotEmpty) {
      await prefs.setString('user_payment_contact', entered);
    }
    onAfterPrompt?.call();
    return entered;
  }

  static Future<void> launchLegalUrl(
    String urlString, {
    AppLogger? logger,
  }) async {
    try {
      await launchUrl(Uri.parse(urlString), mode: LaunchMode.externalApplication);
    } catch (e) {
      logger?.warning('Could not launch legal url $urlString: $e');
    }
  }

  static String formatCurrency(
    BuildContext context, {
    required double amount,
    required String currency,
    int decimalDigits = 0,
  }) {
    return NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
      name: currency,
      decimalDigits: decimalDigits,
    ).format(amount);
  }

  /// Darkens [accent] just enough for pure white foreground text to satisfy
  /// WCAG AA contrast (`>= 4.5:1`, luminance `<= 0.18`).
  static Color resolvePillBackground(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    var current = accent;
    var lightness = hsl.lightness;
    while ((1.05 / (current.computeLuminance() + 0.05)) < 4.5 && lightness > 0.14) {
      lightness = (lightness - 0.05).clamp(0.14, 1.0);
      current = hsl
          .withSaturation((hsl.saturation + 0.06).clamp(0.0, 1.0))
          .withLightness(lightness)
          .toColor();
    }
    return current;
  }

  static Color resolveReadableAccent(Color accent, {required bool isDark}) {
    if (isDark) {
      return accent.computeLuminance() < 0.25 ? AppColors.indigo400 : accent;
    }
    if (accent.computeLuminance() <= 0.24) return accent;
    for (var t = 0.14; t <= 0.65; t += 0.08) {
      final candidate = Color.lerp(accent, Colors.black, t)!;
      if (candidate.computeLuminance() <= 0.24) return candidate;
    }
    return AppColors.slate900;
  }
}

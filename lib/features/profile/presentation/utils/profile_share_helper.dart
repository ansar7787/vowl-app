import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/social_share/services/social_share_rasterizer.dart';

/// Captures the [ProfilePassportCard] boundary and shares invite copy.
class ProfileShareHelper {
  const ProfileShareHelper._();

  static Future<void> sharePassport({
    required GlobalKey boundaryKey,
    required UserEntity user,
  }) async {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}

    final code = user.referralCode?.trim() ?? '';
    final shareText = code.isNotEmpty
        ? 'Proud of my English learning progress on Vowl!\n'
            'Use invite code $code for 100 Bonus Coins & VIP perks:\n'
            '${AppUrls.invite(code)}'
        : 'Join me on Vowl to level up your English:\n${AppUrls.baseDomain}';

    try {
      await SocialShareRasterizer.captureAndShare(
        boundaryKey: boundaryKey,
        shareText: shareText,
        subject: 'My Vowl Learner Passport',
      );
    } catch (_) {
      try {
        await SharePlus.instance.share(
          ShareParams(text: shareText, subject: 'My Vowl Learner Passport'),
        );
      } catch (_) {}
    }
  }
}

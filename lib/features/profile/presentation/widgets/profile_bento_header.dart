import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Compact sticky Clean Swiss Bento command bar for `/profile` (`<= 130` lines).
class ProfileBentoHeader extends StatelessWidget {
  final UserEntity? user;
  final VoidCallback onShare;

  const ProfileBentoHeader({
    super.key,
    required this.user,
    required this.onShare,
  });

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final isVip = user?.isPremium ?? false;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isVip ? amberAccent : indigoAccent,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('profile.title', fallback: 'Profile'),
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (user != null) ...[
            _HeaderSquareButton(
              icon: Icons.ios_share_rounded,
              semanticsLabel: context.tr(
                'profile.share_title',
                fallback: 'Share Profile',
              ),
              onTap: () {
                _haptic();
                onShare();
              },
            ),
            const SizedBox(width: 8),
          ],
          _HeaderSquareButton(
            icon: Icons.settings_outlined,
            semanticsLabel: context.tr('common.settings', fallback: 'Settings'),
            onTap: () {
              _haptic();
              context.push(AppRouter.settingsRoute);
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderSquareButton extends StatelessWidget {
  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;

  const _HeaderSquareButton({
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Icon(icon, size: 18, color: tokens.textPrimary),
          ),
        ),
      ),
    );
  }
}

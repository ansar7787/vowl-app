import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Shared navigation back action that honors both GoRouter and Navigator stacks.
void _handleHeaderBack(BuildContext context, VoidCallback? onBack) {
  try {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
  } catch (_) {}
  if (onBack != null) {
    onBack();
    return;
  }
  final router = GoRouter.maybeOf(context);
  if (router != null && router.canPop()) {
    router.pop();
    return;
  }
  Navigator.of(context).maybePop();
}

/// Shared matte tactile back keycap matching Home/Games/Profile app bars.
class VowlBackKeycapButton extends StatelessWidget {
  final VoidCallback? onTap;
  final IconData icon;

  const VowlBackKeycapButton({
    super.key,
    this.onTap,
    this.icon = Icons.arrow_back_ios_new_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final backLabel = context.tr('common.back', fallback: 'Back');

    return Semantics(
      button: true,
      label: backLabel,
      child: SizedBox(
        width: 40.r,
        height: 40.r,
        child: VowlTactileCard(
          onTap: () => _handleHeaderBack(context, onTap),
          padding: EdgeInsets.zero,
          borderRadius: 13.r,
          lipThickness: 2.0,
          enableShadow: false,
          backgroundColor: tokens.surface,
          borderColor: tokens.border,
          semanticsLabel: backLabel,
          child: Center(
            child: Icon(
              icon,
              size: 18.r,
              color: tokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _VowlSubPageHeaderRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;
  final IconData backIcon;
  final bool centerTitle;
  final bool uppercaseTitle;

  const _VowlSubPageHeaderRow({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
    required this.backIcon,
    required this.centerTitle,
    required this.uppercaseTitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final displayTitle = uppercaseTitle ? title.toUpperCase() : title;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final isTightScreen =
        MediaQuery.sizeOf(context).width < 340 || textScale >= 1.45;

    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centerTitle && trailing == null && !isTightScreen
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          displayTitle,
          softWrap: true,
          textAlign: centerTitle && trailing == null && !isTightScreen
              ? TextAlign.center
              : TextAlign.start,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: uppercaseTitle ? 15.sp : 18.sp,
            fontWeight: FontWeight.w900,
            color: tokens.textPrimary,
            letterSpacing: uppercaseTitle ? 1.2 : -0.3,
            height: 1.15,
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          SizedBox(height: 2.h),
          Text(
            subtitle!,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
              height: 1.2,
            ),
          ),
        ],
      ],
    );

    if (isTightScreen && trailing != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VowlBackKeycapButton(onTap: onBack, icon: backIcon),
              SizedBox(width: 10.w),
              Expanded(child: titleBlock),
            ],
          ),
          SizedBox(height: 8.h),
          Align(alignment: AlignmentDirectional.centerEnd, child: trailing!),
        ],
      );
    }

    return Row(
      children: [
        VowlBackKeycapButton(onTap: onBack, icon: backIcon),
        SizedBox(width: 12.w),
        Expanded(child: titleBlock),
        if (trailing != null) ...[
          SizedBox(width: 10.w),
          trailing!,
        ] else if (centerTitle) ...[
          SizedBox(width: 40.r),
        ],
      ],
    );
  }
}

/// Box header for sub-pages using `Column` + `Expanded` layouts.
class VowlSubPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;
  final IconData backIcon;
  final bool centerTitle;
  final bool uppercaseTitle;
  final EdgeInsetsGeometry? padding;

  const VowlSubPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
    this.backIcon = Icons.arrow_back_ios_new_rounded,
    this.centerTitle = false,
    this.uppercaseTitle = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding:
              padding ??
              EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: 10.h,
              ),
          child: _VowlSubPageHeaderRow(
            title: title,
            subtitle: subtitle,
            trailing: trailing,
            onBack: onBack,
            backIcon: backIcon,
            centerTitle: centerTitle,
            uppercaseTitle: uppercaseTitle,
          ),
        ),
      ),
    );
  }
}

/// Unified Playful-Crisp `SliverAppBar` matching `ProfileSliverAppBar` and `GamesAppBar`.
class VowlSliverSubPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;
  final IconData backIcon;
  final bool centerTitle;
  final bool uppercaseTitle;
  final bool pinned;
  final bool floating;
  final bool snap;

  const VowlSliverSubPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
    this.backIcon = Icons.arrow_back_ios_new_rounded,
    this.centerTitle = false,
    this.uppercaseTitle = false,
    this.pinned = true,
    this.floating = false,
    this.snap = false,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final isTightScreen =
        MediaQuery.sizeOf(context).width < 340 || textScale >= 1.45;
    final baseHeight = subtitle != null ? 68.h : 58.h;
    final extraTrailingHeight = isTightScreen && trailing != null ? 44.h : 0.0;
    final toolbarHeight =
        (baseHeight * textScale.clamp(1.0, 1.65)) + extraTrailingHeight;

    return SliverAppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      pinned: pinned,
      floating: floating,
      snap: snap,
      automaticallyImplyLeading: false,
      toolbarHeight: toolbarHeight,
      titleSpacing: AppSpacing.screen,
      title: _VowlSubPageHeaderRow(
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        onBack: onBack,
        backIcon: backIcon,
        centerTitle: centerTitle,
        uppercaseTitle: uppercaseTitle,
      ),
    );
  }
}

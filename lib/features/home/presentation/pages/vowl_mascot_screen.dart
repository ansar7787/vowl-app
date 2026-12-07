import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'dart:ui';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:auto_size_text/auto_size_text.dart';

/// Companion mascot screen for equipping skins, backgrounds, and styling avatars.
class VowlMascotScreen extends StatefulWidget {
  /// Creates a [VowlMascotScreen].
  const VowlMascotScreen({super.key});

  @override
  State<VowlMascotScreen> createState() => _VowlMascotScreenState();
}

class _VowlMascotScreenState extends State<VowlMascotScreen> {
  final ValueNotifier<int> _activeTabIndex = ValueNotifier(0);
  final ValueNotifier<String> _previewEmotion = ValueNotifier('neutral');
  final ValueNotifier<AccessorySlot?> _selectedSlotFilter = ValueNotifier(null);
  late final HapticService _hapticService;
  String? _lastPrecachedSignature;

  /// Tracks the ID of the specific item currently being purchased/equipped.
  /// `null` means no item is processing. Replaces the old global boolean
  /// `_isProcessing` that blocked ALL tiles simultaneously with no per-item
  /// visual feedback.
  final ValueNotifier<String?> _processingItemId = ValueNotifier(null);

  @override
  void initState() {
    super.initState();
    _hapticService = di.sl<HapticService>();
    BuddyAvatar.precacheShopCatalog();
  }

  /// Starts a 5-second safety timeout that clears [_processingItemId] if
  /// the BlocListener hasn't already cleared it. Prevents the UI from
  /// staying locked forever if a server response is lost.
  void _startSafetyTimeout(String itemId) {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _processingItemId.value == itemId) {
        _processingItemId.value = null;
      }
    });
  }

  void _showModernSnackbar(
    BuildContext context,
    String message,
    bool isSuccess,
  ) {
    CustomSnackBar.show(
      context: context,
      message: message,
      type: isSuccess ? CustomSnackBarType.success : CustomSnackBarType.error,
    );
  }

  @override
  void dispose() {
    _activeTabIndex.dispose();
    _previewEmotion.dispose();
    _selectedSlotFilter.dispose();
    _processingItemId.dispose();
    super.dispose();
  }

  void _precacheActiveCompanion(UserEntity user) {
    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final equipped = user.effectiveEquippedAccessories;
    final signature =
        '$buddyKey:${equipped.entries.map((e) => '${e.key.name}=${e.value}').join(',')}';
    if (_lastPrecachedSignature == signature) return;
    _lastPrecachedSignature = signature;
    BuddyAvatar.precache(buddyKey, equipped: equipped);
  }

  @override
  Widget build(BuildContext context) {
    final isMidnight =
        (Theme.of(context).brightness == Brightness.dark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    final surfaceColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.canvasDark : Colors.white);
    final textColor = isDark ? Colors.white : AppColors.slate900;

    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, curr) =>
          (curr.lastPurchaseType != null &&
              curr.lastPurchaseType != prev.lastPurchaseType) ||
          (prev.isLoading && !curr.isLoading),
      listener: (context, state) {
        // Clear per-item processing immediately on any server response
        // (both purchases AND non-purchase equip / buddy switch actions).
        if (mounted) _processingItemId.value = null;

        if (state.lastPurchaseType == null) {
          if (state.message != null && state.message!.isNotEmpty) {
            _hapticService.error();
            _showModernSnackbar(context, state.message!, false);
          }
          return;
        }

        if (state.lastPurchaseSuccess == true) {
          _hapticService.success();
          _showModernSnackbar(
            context,
            state.lastPurchaseType == 'vowl_mascot'
                ? context.tr(
                    'vowl_mascot.feedback_mascot_linked',
                    fallback: 'Buddy unlocked!',
                  )
                : context.tr(
                    'vowl_mascot.feedback_augment_integrated',
                    fallback: 'Accessory unlocked!',
                  ),
            true,
          );
        } else if (state.lastPurchaseSuccess == false) {
          _hapticService.error();
          _showModernSnackbar(
            context,
            state.message ??
                context.tr(
                  'vowl_mascot.feedback_sync_failed',
                  fallback: 'Couldn\'t complete purchase. Please try again.',
                ),
            false,
          );
        }
        context.read<ProfileBloc>().add(const ProfileClearPurchaseFeedback());
      },
      child: BlocSelector<AuthBloc, AuthState, UserEntity?>(
        selector: (state) => state.user,
        builder: (context, user) {
          if (user == null) {
            return Scaffold(
              backgroundColor: surfaceColor,
              resizeToAvoidBottomInset: false,
              body: const SafeArea(child: HomeShimmerLoading()),
            );
          }

          _precacheActiveCompanion(user);
          final bottomPad = MediaQuery.of(context).padding.bottom;

          return Scaffold(
            backgroundColor: surfaceColor,
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: _activeTabIndex,
                  builder: (context, activeTabIndex, _) {
                    return ValueListenableBuilder<String?>(
                      valueListenable: _processingItemId,
                      builder: (context, processingId, _) {
                        return ValueListenableBuilder<String>(
                          valueListenable: _previewEmotion,
                          builder: (context, previewEmotion, _) {
                            return CustomScrollView(
                              physics: const BouncingScrollPhysics(),
                              slivers: [
                                _buildSliverAppBar(
                                  context,
                                  user,
                                  textColor,
                                  isDark,
                                  primaryColor,
                                ),

                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      20.w,
                                      14.h,
                                      20.w,
                                      0,
                                    ),
                                    child: RepaintBoundary(
                                      child: _buildWardrobePreviewCard(
                                        context,
                                        user,
                                        isDark,
                                        primaryColor,
                                        textColor,
                                        previewEmotion,
                                      ),
                                    ),
                                  ),
                                ),

                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16.h),
                                    child: RepaintBoundary(
                                      child: _buildTabSwitcher(
                                        isDark,
                                        primaryColor,
                                        textColor,
                                        activeTabIndex,
                                      ),
                                    ),
                                  ),
                                ),

                                // Bottom padding accounts for device safe area
                                SliverPadding(
                                  padding: EdgeInsets.only(
                                    bottom: bottomPad + 32.h,
                                  ),
                                  sliver: activeTabIndex == 0
                                      ? _buildSelectionSliver(
                                          context,
                                          user,
                                          isDark,
                                          primaryColor,
                                          textColor,
                                          processingId,
                                        )
                                      : _buildBoutiqueSliver(
                                          context,
                                          user,
                                          isDark,
                                          primaryColor,
                                          textColor,
                                          processingId,
                                        ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // Sliver App Bar
  // ===========================================================================

  Widget _buildSliverAppBar(
    BuildContext context,
    UserEntity user,
    Color textColor,
    bool isDark,
    Color primaryColor,
  ) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return SliverAppBar(
      expandedHeight: 100.h,
      collapsedHeight: 70.h,
      pinned: true,
      floating: false,
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      elevation: 0,
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.4),
              border: Border(
                bottom: BorderSide(
                  color: primaryColor.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
            ),
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            child: FlexibleSpaceBar(
              centerTitle: true,
              titlePadding: EdgeInsets.zero,
              title: LayoutBuilder(
                builder: (context, constraints) {
                  // Adjust threshold since we reduced max height
                  final isCollapsed = constraints.maxHeight <= 80.h;
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 10.h,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Left side: Back Button
                          Positioned(
                            left: 0,
                            child: Semantics(
                              button: true,
                              label: context.tr(
                                'common.back',
                                fallback: 'Back',
                              ),
                              child: ScaleButton(
                                onTap: () {
                                  if (context.canPop()) {
                                    context.pop();
                                  } else {
                                    context.go(AppRouter.homeRoute);
                                  }
                                },
                                child: Container(
                                  constraints: BoxConstraints(
                                    minWidth: 48.r,
                                    minHeight: 48.r,
                                  ),
                                  alignment: Alignment.center,
                                  child: ExcludeSemantics(
                                    child: Container(
                                      padding: EdgeInsets.all(8.r),
                                      decoration: BoxDecoration(
                                        color: textColor.withValues(
                                          alpha: 0.05,
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: textColor.withValues(
                                            alpha: 0.1,
                                          ),
                                        ),
                                      ),
                                      child: Icon(
                                        isRtl
                                            ? Icons.arrow_forward_ios_rounded
                                            : Icons.arrow_back_ios_new_rounded,
                                        color: textColor,
                                        size: 14.r,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Center: Titles
                          Align(
                            alignment: Alignment.center,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 70.w),
                              child: isCollapsed
                                  ? AutoSizeText(
                                      context.tr(
                                        'vowl_mascot.nest_title',
                                        fallback: 'VOWL NEST',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w900,
                                        color: textColor,
                                        letterSpacing: 2,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      minFontSize: 10,
                                      overflow: TextOverflow.visible,
                                    )
                                  : Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        () {
                                          final titleText = AutoSizeText(
                                            context.tr(
                                              'vowl_mascot.nest_title',
                                              fallback: 'VOWL NEST',
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 20.sp,
                                              fontWeight: FontWeight.w900,
                                              color: textColor,
                                              letterSpacing: 2,
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            minFontSize: 12,
                                            overflow: TextOverflow.visible,
                                          );
                                          return VowlMotion.shouldReduceMotion(
                                                context,
                                              )
                                              ? titleText
                                              : titleText.animate().fadeIn();
                                        }(),
                                        AutoSizeText(
                                          context.tr(
                                            'vowl_mascot.nest_subtitle',
                                            fallback: 'Manage your companion',
                                          ),
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? AppColors.slate300
                                                : primaryColor,
                                            letterSpacing: 1.0,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          minFontSize: 8,
                                          overflow: TextOverflow.visible,
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          // Right side: Coins
                          Positioned(
                            right: 0,
                            child: _buildGreenDollarDisplay(
                              context,
                              user,
                              isDark,
                              primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreenDollarDisplay(
    BuildContext context,
    UserEntity user,
    bool isDark,
    Color primaryColor,
  ) {
    // One-shot entrance animation — no infinite shimmer. The old infinite
    // shimmer burned GPU every frame and psychologically signaled "loading"
    // when nothing was loading.
    final pill = Semantics(
      label: context.tr(
        'home.coins_value_label',
        fallback: 'Coins',
        args: [user.coins.toString()],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VowlCoinIcon(size: 13.r),
              SizedBox(width: 4.w),
              Text(
                NumberFormat.decimalPattern().format(user.coins),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 10.sp,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );

    if (!VowlMotion.shouldReduceMotion(context)) {
      return pill
          .animate()
          .fadeIn(duration: 600.ms)
          .slideX(begin: 0.1, duration: 600.ms, curve: Curves.easeOutCubic);
    }
    return pill;
  }

  // ===========================================================================
  // Tab Switcher — Animated Sliding Pill
  // ===========================================================================

  Widget _buildTabSwitcher(
    bool isDark,
    Color primaryColor,
    Color textColor,
    int activeTabIndex,
  ) {
    final tabs = [
      context.tr('vowl_mascot.tab_buddies', fallback: 'BUDDIES'),
      context.tr('vowl_mascot.tab_accessories', fallback: 'ACCESSORIES'),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: GlassTile(
        borderRadius: BorderRadius.circular(20.r),
        padding: EdgeInsets.all(5.r),
        blur: 0,
        child: SizedBox(
          height: 44.h,
          child: Stack(
            children: [
              // ── Sliding pill indicator ─────────────────────────────
              AnimatedAlign(
                alignment: activeTabIndex == 0
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(15.r),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Tab labels (always visible, on top of pill) ────────
              Row(
                children: List.generate(tabs.length, (index) {
                  final isSelected = activeTabIndex == index;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: tabs[index],
                      child: GestureDetector(
                        onTap: () {
                          _hapticService.selection();
                          _activeTabIndex.value = index;
                        },
                        behavior: HitTestBehavior.opaque,
                        child: ExcludeSemantics(
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w900,
                                color: isSelected
                                    ? (isDark
                                          ? AppColors.indigo400
                                          : primaryColor)
                                    : (isDark
                                          ? AppColors.slate400
                                          : AppColors.slate600),
                                letterSpacing: 1.0,
                              ),
                              child: Text(
                                tabs[index],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openRenameBuddyDialog(
    BuildContext context,
    UserEntity user,
  ) async {
    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final currentCustom = user.getBuddyNickname(buddyKey);
    final result = await BuddyRenameDialog.show(
      context,
      mascotId: buddyKey,
      currentNickname: currentCustom,
    );
    if (result == null || !context.mounted) return;

    final nextNickname = result.customNickname;
    if (nextNickname == currentCustom) return;

    context.read<AuthBloc>().add(
      AuthUpdateUserPreferencesRequested(
        buddyNickname: nextNickname,
        clearBuddyNickname: nextNickname == null,
        buddyNicknameTargetMascotId: buddyKey,
      ),
    );
    try {
      await _hapticService.success();
    } catch (_) {}
    if (!context.mounted) return;
    CustomSnackBar.show(
      context: context,
      message: context.tr(
        'vowl_mascot.buddy_renamed_toast',
        fallback: 'Buddy name updated!',
      ),
      type: CustomSnackBarType.success,
    );
  }

  // ===========================================================================
  // Wardrobe Preview Stage — Large BuddyAvatar, Mood Preview & 2x2 Slot Grid
  // ===========================================================================

  Widget _buildWardrobePreviewCard(
    BuildContext context,
    UserEntity user,
    bool isDark,
    Color primaryColor,
    Color textColor,
    String previewEmotion,
  ) {
    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final buddyName = VowlAssets.resolveBuddyDisplayName(
      buddyKey,
      customNickname: user.getBuddyNickname(buddyKey),
      context: context,
    );
    final buddyTrait = VowlAssets.getMascotTrait(buddyKey, context: context);
    final equipped = user.effectiveEquippedAccessories;

    Widget buildSlotCard(AccessorySlot slot) {
      final equippedId = equipped[slot];
      final hasItem = VowlAssets.hasAccessory(equippedId);
      final slotTitle = context.tr(
        'vowl_mascot.slot_${slot.name}',
        fallback: '${slot.name[0].toUpperCase()}${slot.name.substring(1)}',
      );
      final itemLabel = hasItem
          ? VowlAssets.getAccessoryName(equippedId!, context: context)
          : context.tr('vowl_mascot.slot_empty', fallback: 'Empty');

      return GestureDetector(
        onTap: () => _onTapWardrobeSlotChip(context, user, slot, equippedId),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: hasItem
                ? primaryColor.withValues(alpha: 0.1)
                : textColor.withValues(alpha: 0.035),
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: hasItem
                  ? primaryColor.withValues(alpha: 0.35)
                  : textColor.withValues(alpha: 0.09),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24.r,
                height: 24.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasItem
                      ? primaryColor.withValues(alpha: 0.14)
                      : textColor.withValues(alpha: 0.05),
                ),
                child: Center(
                  child: hasItem
                      ? SvgPicture.asset(
                          VowlAssets.accessoryShopIconSvg(equippedId!),
                          width: 16.r,
                          height: 16.r,
                          fit: BoxFit.contain,
                          placeholderBuilder: (_) =>
                              SizedBox(width: 16.r, height: 16.r),
                          errorBuilder: (_, _, _) => Text(
                            VowlAssets.getAccessoryEmoji(equippedId),
                            style: TextStyle(fontSize: 12.sp, height: 1.0),
                          ),
                        )
                      : Icon(
                          Icons.add_rounded,
                          size: 14.r,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate500,
                        ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      slotTitle.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 8.sp,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.slate400
                            : AppColors.slate500,
                        letterSpacing: 0.8,
                      ),
                      maxLines: 1,
                    ),
                    Text(
                      itemLabel,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: hasItem
                            ? (isDark ? Colors.white : textColor)
                            : (isDark
                                  ? AppColors.slate400
                                  : AppColors.slate500),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (hasItem)
                Icon(
                  Icons.close_rounded,
                  size: 14.r,
                  color: isDark ? AppColors.slate300 : primaryColor,
                ),
            ],
          ),
        ),
      );
    }

    return GlassTile(
      borderRadius: BorderRadius.circular(24.r),
      blur: 0,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              primaryColor.withValues(alpha: isDark ? 0.12 : 0.07),
              Colors.transparent,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 92.r,
                  height: 92.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Center(
                    child: RepaintBoundary(
                      child: BuddyAvatar(
                        buddyKey: buddyKey,
                        emotion: previewEmotion,
                        equipped: equipped,
                        size: 82.r,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      buddyName.toUpperCase(),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 18.sp,
                                        fontWeight: FontWeight.w900,
                                        color: textColor,
                                        letterSpacing: 0.8,
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                BuddyEditChip(
                                  onTap: () =>
                                      _openRenameBuddyDialog(context, user),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 7.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              '${equipped.length}/4',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? AppColors.indigo400
                                    : primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        buddyTrait,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.slate300
                              : AppColors.slate600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              context.tr(
                'vowl_mascot.preview_mood_label',
                fallback: 'Preview Mood',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 9.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.slate400 : AppColors.slate500,
                letterSpacing: 0.6,
              ),
            ),
            SizedBox(height: 6.h),
            // Full-width emotion preview buttons under the buddy header
            Row(
              children: [
                for (int i = 0; i < VowlAssets.previewEmotions.length; i++) ...[
                  if (i > 0) SizedBox(width: 6.w),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final emotion = VowlAssets.previewEmotions[i];
                        final isActive = previewEmotion == emotion;
                        return Semantics(
                          button: true,
                          selected: isActive,
                          label: 'Preview $emotion emotion',
                          child: GestureDetector(
                            onTap: () {
                              _hapticService.selection();
                              _previewEmotion.value =
                                  isActive ? 'neutral' : emotion;
                            },
                            child: Container(
                              constraints: BoxConstraints(minHeight: 30.h),
                              alignment: Alignment.center,
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? primaryColor.withValues(alpha: 0.2)
                                    : textColor.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: isActive
                                      ? primaryColor
                                      : textColor.withValues(alpha: 0.12),
                                ),
                              ),
                              child: AutoSizeText(
                                emotion.toUpperCase(),
                                maxLines: 1,
                                minFontSize: 6,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isActive
                                      ? (isDark
                                            ? AppColors.indigo400
                                            : primaryColor)
                                      : (isDark
                                            ? AppColors.slate300
                                            : AppColors.slate600),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: 12.h),
            // 2x2 evenly aligned Wardrobe Slot Grid (Head, Neck, Aura, Charm)
            Row(
              children: [
                Expanded(child: buildSlotCard(AccessorySlot.head)),
                SizedBox(width: 8.w),
                Expanded(child: buildSlotCard(AccessorySlot.neck)),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(child: buildSlotCard(AccessorySlot.aura)),
                SizedBox(width: 8.w),
                Expanded(child: buildSlotCard(AccessorySlot.charm)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _onTapWardrobeSlotChip(
    BuildContext context,
    UserEntity user,
    AccessorySlot slot,
    String? equippedId,
  ) {
    if (equippedId != null) {
      if (_processingItemId.value != null) return;
      _processingItemId.value = equippedId;
      _hapticService.selection();
      final equipped = user.effectiveEquippedAccessories;
      context.read<ProfileBloc>().add(
        equipped.length <= 1
            ? const ProfileEquipVowlAccessoryRequested(null)
            : ProfileEquipVowlAccessoryRequested(null, slot: slot),
      );
      _startSafetyTimeout(equippedId);
      return;
    }

    // Quick-equip when exactly one owned item matches the slot; otherwise
    // jump straight to the Accessories tab filtered by that slot so the user
    // can pick among options or browse items to unlock.
    final ownedForSlot = user.vowlOwnedAccessories
        .where(
          (id) =>
              VowlAssets.hasAccessory(id) &&
              VowlAssets.getAccessorySlot(id) == slot,
        )
        .toList();

    _hapticService.selection();
    if (ownedForSlot.length == 1) {
      if (_processingItemId.value != null) return;
      final itemId = ownedForSlot.first;
      _processingItemId.value = itemId;
      context.read<ProfileBloc>().add(
        ProfileEquipVowlAccessoryRequested(itemId),
      );
      _startSafetyTimeout(itemId);
    } else {
      _selectedSlotFilter.value = slot;
      _activeTabIndex.value = 1;
    }
  }

  // ===========================================================================
  // Companion Tab — Mascot Selection Grid
  // ===========================================================================

  Widget _buildSelectionSliver(
    BuildContext context,
    UserEntity user,
    bool isDark,
    Color primaryColor,
    Color textColor,
    String? processingId,
  ) {
    final mascots = VowlAssets.mascotMap.keys.toList()
      ..sort(
        (a, b) => VowlAssets.getMascotPrice(
          a,
        ).compareTo(VowlAssets.getMascotPrice(b)),
      );
    // Responsive: 3 columns on tablets (>600dp), 2 on phones.
    final crossAxisCount = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          _buildSectionHeader(
            context.tr('vowl_mascot.section_buddies', fallback: 'BUDDIES'),
            textColor,
            isDark,
          ),
          SizedBox(height: 16.h),
          MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.0,
            maxScaleFactor: 1.3,
            child: RepaintBoundary(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: crossAxisCount > 2 ? 0.76 : 0.78,
                  crossAxisSpacing: 14.w,
                  mainAxisSpacing: 14.h,
                ),
                itemCount: mascots.length,
                itemBuilder: (context, index) {
                  final id = mascots[index];
                  final emoji = VowlAssets.mascotMap[id]!;
                  final isSelected =
                      user.vowlMascot == id ||
                      (user.vowlMascot == null && id == 'vowl_prime');
                  final name = VowlAssets.resolveBuddyDisplayName(
                    id,
                    customNickname: user.getBuddyNickname(id),
                    context: context,
                  );
                  final isOwned = user.vowlOwnedMascots.contains(id);
                  final price = VowlAssets.getMascotPrice(id);

                  return _buildMascotTile(
                    context,
                    id,
                    name,
                    emoji,
                    isSelected,
                    isOwned,
                    price,
                    isDark,
                    primaryColor,
                    textColor,
                    user,
                    processingId,
                  );
                },
              ),
            ),
          ),
          SizedBox(height: 32.h),
          if (user.vowlMascot != null)
            RepaintBoundary(
              child: _buildEquippedSection(
                context,
                user,
                isDark,
                primaryColor,
                textColor,
              ),
            ),
        ]),
      ),
    );
  }

  // ===========================================================================
  // Boutique Tab — Accessory Grid
  // ===========================================================================

  Widget _buildBoutiqueSliver(
    BuildContext context,
    UserEntity user,
    bool isDark,
    Color primaryColor,
    Color textColor,
    String? processingId,
  ) {
    final equipped = user.effectiveEquippedAccessories;
    final crossAxisCount = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;

    return ValueListenableBuilder<AccessorySlot?>(
      valueListenable: _selectedSlotFilter,
      builder: (context, selectedSlot, _) {
        final accessories =
            VowlAssets.accessoryMap.keys
                .where(
                  (id) =>
                      selectedSlot == null ||
                      VowlAssets.getAccessorySlot(id) == selectedSlot,
                )
                .toList()
              ..sort(
                (a, b) => VowlAssets.getAccessoryPrice(
                  a,
                ).compareTo(VowlAssets.getAccessoryPrice(b)),
              );

        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildSectionHeader(
                context.tr(
                  'vowl_mascot.section_accessories',
                  fallback: 'ACCESSORIES',
                ),
                textColor,
                isDark,
              ),
              SizedBox(height: 12.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildSlotFilterChip(
                      key: const ValueKey('slot_filter_all'),
                      label: 'ALL',
                      isSelected: selectedSlot == null,
                      isDark: isDark,
                      primaryColor: primaryColor,
                      textColor: textColor,
                      onTap: () {
                        _hapticService.selection();
                        _selectedSlotFilter.value = null;
                      },
                    ),
                    for (final slot in AccessorySlot.values) ...[
                      SizedBox(width: 8.w),
                      _buildSlotFilterChip(
                        key: ValueKey('slot_filter_${slot.name}'),
                        label: slot.name.toUpperCase(),
                        isSelected: selectedSlot == slot,
                        isDark: isDark,
                        primaryColor: primaryColor,
                        textColor: textColor,
                        onTap: () {
                          _hapticService.selection();
                          _selectedSlotFilter.value = slot;
                        },
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              MediaQuery.withClampedTextScaling(
                minScaleFactor: 1.0,
                maxScaleFactor: 1.3,
                child: RepaintBoundary(
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: crossAxisCount > 2 ? 0.74 : 0.76,
                      crossAxisSpacing: 14.w,
                      mainAxisSpacing: 14.h,
                    ),
                    itemCount: accessories.length,
                    itemBuilder: (context, index) {
                      final id = accessories[index];
                      final emoji = VowlAssets.accessoryMap[id]!;
                      final name = VowlAssets.getAccessoryName(
                        id,
                        context: context,
                      );
                      final price = VowlAssets.accessoryPrices[id]!;
                      final slot = VowlAssets.getAccessorySlot(id);
                      final isOwned = user.vowlOwnedAccessories.contains(id);
                      final isEquipped = equipped[slot] == id;

                      return _buildAccessoryTile(
                        context,
                        id,
                        name,
                        emoji,
                        price,
                        slot,
                        isOwned,
                        isEquipped,
                        isDark,
                        primaryColor,
                        textColor,
                        user,
                        processingId,
                      );
                    },
                  ),
                ),
              ),
              SizedBox(height: 100.h),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildSlotFilterChip({
    Key? key,
    required String label,
    required bool isSelected,
    required bool isDark,
    required Color primaryColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.2)
              : textColor.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : textColor.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.sp,
            fontWeight: FontWeight.w800,
            color: isSelected
                ? (isDark ? AppColors.indigo400 : primaryColor)
                : (isDark ? AppColors.slate300 : AppColors.slate600),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // Mascot Tile
  // ===========================================================================

  Widget _buildMascotTile(
    BuildContext context,
    String id,
    String name,
    String emoji,
    bool isSelected,
    bool isOwned,
    int price,
    bool isDark,
    Color primaryColor,
    Color textColor,
    UserEntity user,
    String? processingId,
  ) {
    final canAfford = isOwned || user.coins >= price;
    final isProcessing = processingId == id;

    final trait = VowlAssets.getMascotTrait(id, context: context);
    final statusLabel = isSelected
        ? context.tr('vowl_mascot.equipped_status', fallback: 'Equipped')
        : isOwned
        ? context.tr('vowl_mascot.owned_label', fallback: 'SELECT')
        : (canAfford
              ? context.tr(
                  'vowl_mascot.price_coins_label',
                  args: ['$price'],
                  fallback: '$price coins',
                )
              : context.tr('vowl_mascot.locked_label', fallback: 'Locked'));

    // ── Avatar widget ──────────────────────────────────────────────────
    // The buddy emoji ALWAYS stays visible — even during loading. A
    // circular progress ring wraps around it instead of replacing it.
    // Hiding the buddy on tap felt jarring; the user needs to see what
    // they picked.
    Widget avatar = Container(
      width: 60.r,
      height: 60.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected
            ? primaryColor.withValues(alpha: 0.15)
            : (!isOwned && !canAfford)
            ? textColor.withValues(alpha: 0.02)
            : textColor.withValues(alpha: 0.03),
      ),
      child: Center(
        child: AnimatedOpacity(
          opacity: isProcessing ? 0.5 : ((!isOwned && !canAfford) ? 0.4 : 1.0),
          duration: const Duration(milliseconds: 300),
          child: RepaintBoundary(
            child: BuddyAvatar(
              buddyKey: id,
              emotion: isSelected ? 'happy' : 'neutral',
              equipped: isSelected
                  ? user.effectiveEquippedAccessories
                  : const {},
              size: 50.r,
            ),
          ),
        ),
      ),
    );

    // When processing: wrap the avatar with a sleek progress ring so the
    // user sees "this buddy is loading" — not "the buddy vanished."
    if (isProcessing) {
      avatar = Stack(
        alignment: Alignment.center,
        children: [
          avatar,
          SizedBox(
            width: 64.r,
            height: 64.r,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: primaryColor,
            ),
          ),
        ],
      );
    } else if (isSelected) {
      // Only the selected mascot gets a subtle breathing animation.
      // Every other tile is static — no shimmers, no infinite animations.
      if (!VowlMotion.shouldReduceMotion(context)) {
        avatar = avatar
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(
              begin: const Offset(1, 1),
              end: const Offset(1.08, 1.08),
              duration: 2.seconds,
              curve: Curves.easeInOut,
            );
      }
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${name.toUpperCase()}, $statusLabel',
      child: ScaleButton(
        onTap: isSelected || isProcessing
            ? null
            : () {
                if (_processingItemId.value != null) return;

                if (isOwned) {
                  _processingItemId.value = id;
                  _hapticService.light();
                  context.read<ProfileBloc>().add(
                    ProfileUpdateVowlMascotRequested(id),
                  );
                  _startSafetyTimeout(id);
                } else if (canAfford) {
                  _processingItemId.value = id;
                  _hapticService.light();
                  context.read<ProfileBloc>().add(
                    ProfileBuyVowlMascotRequested(id, price),
                  );
                  _startSafetyTimeout(id);
                } else {
                  _hapticService.error();
                  _showModernSnackbar(
                    context,
                    context.tr(
                      'vowl_mascot.feedback_insufficient_coins_mascot',
                      fallback: 'Not enough coins to unlock this buddy.',
                    ),
                    false,
                  );
                }
              },
        child: ExcludeSemantics(
          child: GlassTile(
            borderRadius: BorderRadius.circular(22.r),
            blur: 0,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(
                  color: isSelected
                      ? primaryColor
                      : textColor.withValues(alpha: 0.1),
                  width: isSelected ? 2 : 1,
                ),
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          primaryColor.withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                      )
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(child: Center(child: avatar)),
                  SizedBox(height: 6.h),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Text(
                      name.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w900,
                        color: isSelected
                            ? (isDark ? Colors.white : primaryColor)
                            : (!isOwned && !canAfford)
                            ? (isDark ? AppColors.slate400 : AppColors.slate500)
                            : textColor,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  AutoSizeText(
                    trait,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.slate400
                          : AppColors.slate500,
                    ),
                    maxLines: 1,
                    minFontSize: 7,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8.h),
                  if (isSelected)
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: 34.h),
                      padding: EdgeInsets.symmetric(horizontal: 6.w),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: primaryColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: isDark ? AppColors.indigo400 : primaryColor,
                            size: 13.r,
                          ),
                          SizedBox(width: 4.w),
                          Flexible(
                            child: AutoSizeText(
                              context
                                  .tr(
                                    'vowl_mascot.equipped_status',
                                    fallback: 'Equipped',
                                  )
                                  .toUpperCase(),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? AppColors.indigo400
                                    : primaryColor,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              minFontSize: 6,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(minHeight: 34.h),
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      decoration: BoxDecoration(
                        color: isOwned
                            ? (isDark
                                  ? AppColors.indigo500.withValues(alpha: 0.18)
                                  : primaryColor.withValues(alpha: 0.12))
                            : (canAfford
                                  ? (isDark
                                        ? AppColors.slate800
                                        : primaryColor.withValues(alpha: 0.06))
                                  : (isDark
                                        ? AppColors.slate800
                                        : Colors.grey.withValues(alpha: 0.06))),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isOwned
                              ? (isDark
                                    ? AppColors.indigo400.withValues(alpha: 0.4)
                                    : primaryColor.withValues(alpha: 0.3))
                              : (canAfford
                                    ? (isDark
                                          ? AppColors.slate700
                                          : primaryColor.withValues(
                                              alpha: 0.18,
                                            ))
                                    : (isDark
                                          ? AppColors.slate700
                                          : Colors.grey.withValues(
                                              alpha: 0.18,
                                            ))),
                        ),
                      ),
                      child: Center(
                        child: isOwned
                            ? AutoSizeText(
                                context.tr(
                                  'vowl_mascot.owned_label',
                                  fallback: 'SELECT',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 9.5.sp,
                                  color: isDark
                                      ? AppColors.indigo400
                                      : primaryColor,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                                maxLines: 1,
                                minFontSize: 7,
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  canAfford
                                      ? VowlCoinIcon(size: 12.r)
                                      : Icon(
                                          Icons.lock_rounded,
                                          color: isDark
                                              ? AppColors.slate400
                                              : Colors.grey,
                                          size: 11.r,
                                        ),
                                  SizedBox(width: 4.w),
                                  Flexible(
                                    child: AutoSizeText(
                                      NumberFormat.decimalPattern().format(
                                        price,
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 9.5.sp,
                                        fontWeight: FontWeight.w900,
                                        color: canAfford
                                            ? (isDark
                                                  ? AppColors.indigo400
                                                  : primaryColor)
                                            : (isDark
                                                  ? AppColors.slate300
                                                  : AppColors.slate600),
                                      ),
                                      maxLines: 1,
                                      minFontSize: 6,
                                      overflow: TextOverflow.ellipsis,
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
      ),
    );
  }

  // ===========================================================================
  // Equipped Mascot Section
  // ===========================================================================

  Widget _buildEquippedSection(
    BuildContext context,
    UserEntity user,
    bool isDark,
    Color primaryColor,
    Color textColor,
  ) {
    final buddyKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final mascotName = VowlAssets.resolveBuddyDisplayName(
      buddyKey,
      customNickname: user.getBuddyNickname(buddyKey),
      context: context,
    ).toUpperCase();
    final trait = VowlAssets.getMascotTrait(buddyKey, context: context);
    final equipped = user.effectiveEquippedAccessories;
    final accessoryLabel = equipped.isNotEmpty
        ? equipped.values
              .map((id) => VowlAssets.getAccessoryName(id, context: context))
              .join(', ')
        : context.tr(
            'vowl_mascot.no_accessories',
            fallback: 'No accessories equipped',
          );

    final section = Semantics(
      label:
          '${context.tr('vowl_mascot.active_buddy_label', fallback: 'ACTIVE BUDDY')}: $mascotName. $accessoryLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context.tr(
              'vowl_mascot.section_current_look',
              fallback: 'CURRENT LOOK',
            ),
            textColor,
            isDark,
          ),
          SizedBox(height: 14.h),
          ExcludeSemantics(
            child: GlassTile(
              borderRadius: BorderRadius.circular(22.r),
              blur: 0,
              child: Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        () {
                          final ring = Container(
                            width: 76.r,
                            height: 76.r,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: primaryColor.withValues(alpha: 0.3),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor.withValues(alpha: 0.14),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          );
                          return VowlMotion.shouldReduceMotion(context)
                              ? ring
                              : ring
                                    .animate(
                                      onPlay: (c) => c.repeat(reverse: true),
                                    )
                                    .fade(
                                      begin: 0.6,
                                      end: 1.0,
                                      duration: 3.seconds,
                                      curve: Curves.easeInOut,
                                    );
                        }(),
                        VowlMascot(
                          size: 56.r,
                          state: VowlMascotState.happy,
                          mascotId: buddyKey,
                          equippedAccessories: equipped,
                          level: user.level,
                          useFloatingAnimation: false,
                        ),
                      ],
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'vowl_mascot.active_buddy_label',
                              fallback: 'ACTIVE BUDDY',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.indigo400
                                  : primaryColor,
                              letterSpacing: 1.4,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2.h),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              mascotName,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w900,
                                color: textColor,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            trait,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            children: [
                              Icon(
                                Icons.auto_fix_high_rounded,
                                color: primaryColor,
                                size: 13.r,
                              ),
                              SizedBox(width: 5.w),
                              Expanded(
                                child: Text(
                                  accessoryLabel,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.slate300
                                        : AppColors.slate600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    ScaleButton(
                      onTap: () {
                        _hapticService.selection();
                        _activeTabIndex.value = 1;
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: isDark ? AppColors.indigo400 : primaryColor,
                          size: 18.r,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!VowlMotion.shouldReduceMotion(context)) {
      return section.animate().fadeIn().slideY(begin: 0.12);
    }
    return section;
  }

  // ===========================================================================
  // Accessory Tile
  // ===========================================================================

  Widget _buildAccessoryTile(
    BuildContext context,
    String id,
    String name,
    String emoji,
    int price,
    AccessorySlot slot,
    bool isOwned,
    bool isEquipped,
    bool isDark,
    Color primaryColor,
    Color textColor,
    UserEntity user,
    String? processingId,
  ) {
    final canAfford = user.coins >= price;
    final isProcessing = processingId == id;
    final equipped = user.effectiveEquippedAccessories;
    final hasSlotConflict =
        !isEquipped && equipped.containsKey(slot) && equipped[slot] != id;

    final statusLabel = isOwned
        ? (isEquipped
              ? context.tr('vowl_mascot.remove_btn', fallback: 'REMOVE')
              : context.tr('vowl_mascot.equip_btn', fallback: 'EQUIP'))
        : context.tr(
            'vowl_mascot.price_label',
            fallback: 'Price',
            args: [price.toString()],
          );
    final accessibleActionLabel = '${name.toUpperCase()}, $statusLabel';

    final tile = GlassTile(
      borderRadius: BorderRadius.circular(22.r),
      blur: 0,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: isEquipped ? primaryColor : textColor.withValues(alpha: 0.1),
            width: isEquipped ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: (hasSlotConflict && isOwned)
                      ? AppColors.amber500.withValues(alpha: 0.15)
                      : textColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  slot.name.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 8.sp,
                    fontWeight: FontWeight.w800,
                    color: (hasSlotConflict && isOwned)
                        ? AppColors.amber500
                        : (isDark ? AppColors.slate300 : AppColors.slate500),
                  ),
                ),
              ),
            ),
            Expanded(
              child: () {
                final iconWidget = ExcludeSemantics(
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: (!isOwned && !canAfford) ? 0.4 : 1.0,
                      duration: const Duration(milliseconds: 300),
                      child: RepaintBoundary(
                        child: SvgPicture.asset(
                          VowlAssets.accessoryShopIconSvg(id),
                          width: 48.r,
                          height: 48.r,
                          fit: BoxFit.contain,
                          placeholderBuilder: (_) => ShimmerLoading.circular(
                            width: 44.r,
                            height: 44.r,
                          ),
                          errorBuilder: (_, _, _) => Text(
                            emoji,
                            style: TextStyle(fontSize: 36.sp, height: 1.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
                if (VowlMotion.shouldReduceMotion(context)) {
                  return iconWidget;
                }
                return iconWidget
                    .animate(target: isEquipped ? 1 : 0)
                    .shimmer(color: primaryColor.withValues(alpha: 0.3));
              }(),
            ),
            AutoSizeText(
              name.toUpperCase(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.sp,
                fontWeight: FontWeight.w900,
                color: (!isOwned && !canAfford)
                    ? (isDark ? AppColors.slate400 : AppColors.slate500)
                    : (isDark ? Colors.white : textColor),
                letterSpacing: 0.5,
              ),
              maxLines: 1,
              minFontSize: 6,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 10.h),
            Semantics(
              button: true,
              enabled: isOwned || canAfford,
              label: accessibleActionLabel,
              child: ExcludeSemantics(
                child: isOwned
                    ? _buildActionButton(
                        label: isEquipped
                            ? context.tr(
                                'vowl_mascot.remove_btn',
                                fallback: 'REMOVE',
                              )
                            : context.tr(
                                'vowl_mascot.equip_btn',
                                fallback: 'EQUIP',
                              ),
                        color: isEquipped
                            ? AppColors.gameIncorrect.withValues(alpha: 0.2)
                            : primaryColor.withValues(alpha: 0.15),
                        textColor: isEquipped
                            ? AppColors.gameIncorrect
                            : primaryColor,
                        isLoading: isProcessing,
                        onTap: isProcessing
                            ? null
                            : () {
                                if (_processingItemId.value != null) return;
                                _processingItemId.value = id;
                                _hapticService.selection();
                                context.read<ProfileBloc>().add(
                                  isEquipped
                                      ? (equipped.length <= 1
                                            ? const ProfileEquipVowlAccessoryRequested(
                                                null,
                                              )
                                            : ProfileEquipVowlAccessoryRequested(
                                                null,
                                                slot: slot,
                                              ))
                                      : ProfileEquipVowlAccessoryRequested(id),
                                );
                                _startSafetyTimeout(id);
                              },
                        primaryColor: primaryColor,
                      )
                    : _buildActionButton(
                        label: NumberFormat.decimalPattern().format(price),
                        color: canAfford
                            ? primaryColor.withValues(alpha: 0.1)
                            : (isDark
                                  ? AppColors.slate800
                                  : Colors.grey.withValues(alpha: 0.1)),
                        textColor: canAfford
                            ? (isDark ? AppColors.indigo400 : primaryColor)
                            : (isDark ? AppColors.slate400 : Colors.grey),
                        isLoading: isProcessing,
                        onTap: isProcessing
                            ? null
                            : () {
                                if (_processingItemId.value != null) return;
                                if (canAfford) {
                                  _processingItemId.value = id;
                                  _hapticService.selection();
                                  context.read<ProfileBloc>().add(
                                    ProfileBuyVowlAccessoryRequested(id, price),
                                  );
                                  _startSafetyTimeout(id);
                                } else {
                                  _hapticService.error();
                                  _showModernSnackbar(
                                    context,
                                    context.tr(
                                      'vowl_mascot.feedback_insufficient_coins_accessory',
                                      fallback:
                                          'Not enough coins to unlock this accessory.',
                                    ),
                                    false,
                                  );
                                }
                              },
                        iconWidget: VowlCoinIcon(size: 15.r),
                        primaryColor: primaryColor,
                      ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!VowlMotion.shouldReduceMotion(context)) {
      return tile.animate().fadeIn(delay: 100.ms);
    }
    return tile;
  }

  // ===========================================================================
  // Shared Action Button — Now with loading spinner support
  // ===========================================================================

  Widget _buildActionButton({
    required String label,
    required Color color,
    required Color textColor,
    required VoidCallback? onTap,
    IconData? icon,
    Widget? iconWidget,
    required Color primaryColor,
    bool isLoading = false,
  }) {
    return ScaleButton(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 36.h),
        padding: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: isLoading ? color.withValues(alpha: 0.5) : color,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isLoading
                ? textColor.withValues(alpha: 0.15)
                : textColor.withValues(alpha: 0.3),
          ),
        ),
        child: isLoading
            ? VowlButtonSpinner(size: 16, color: textColor)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (iconWidget != null) ...[
                    iconWidget,
                    SizedBox(width: 4.w),
                  ] else if (icon != null) ...[
                    Icon(icon, size: 14.r, color: textColor),
                    SizedBox(width: 2.w),
                  ],
                  Flexible(
                    child: AutoSizeText(
                      label,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        letterSpacing: 1,
                      ),
                      maxLines: 1,
                      minFontSize: 5,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ===========================================================================
  // Section Header
  // ===========================================================================

  Widget _buildSectionHeader(
    String label,
    Color textColor, [
    bool isDark = false,
  ]) {
    return Semantics(
      header: true,
      child: Row(
        children: [
          SizedBox(
            width: 4.w,
            height: 16.h,
            child: ColoredBox(color: AppColors.gameCorrect),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: AutoSizeText(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : textColor,
                letterSpacing: 2.0,
              ),
              maxLines: 1,
              minFontSize: 8,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/presentation/widgets/loading_overlay.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/image_utils.dart';
import 'package:vowl/features/social_share/services/social_share_rasterizer.dart';

// Decoupled sub-widgets
import 'package:vowl/features/profile/presentation/widgets/profile_header.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_quick_action_hud.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_segmented_tabs.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_arena_card.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_bento_stats.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_badges_list.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_vault_section.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_feature_card.dart';

import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/theme/app_colors.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color059669 = Color(0xFF059669);
  static const Color color4f46e5 = Color(0xFF4F46E5);
}

/// Main user profile screen displaying stats, achievements, preferences, and avatars.
///
/// Refactored to the 10/10 Grandmaster Passport Architecture:
/// - Hero Passport Card with User Avatar & Equipped Mascot Companion.
/// - Floating Quick-Action HUD for Treasury, Daily Streak, and VIP Gift Claim.
/// - Fluid 3-Tab Segmented Controller:
///   1. ⚔️ Journey & Arena (PvP Combat record, Bento XP/Level stats, Learning Report).
///   2. 🏆 Hall of Fame (Badge Collection progress, 3D Badges, Direct Trophy Room link).
///   3. 💎 Vault & Rewards (Ambassador Referral Code, Store, Premium perks).
class ProfileScreen extends StatefulWidget {
  /// Creates a [ProfileScreen].
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _heroPassportKey = GlobalKey();
  String? _pendingLocalPhotoPath;
  late final ScrollController _scrollController;
  bool _ownsScrollController = false;
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    if (di.sl.isRegistered<ScrollController>(instanceName: 'profile')) {
      _scrollController = di.sl<ScrollController>(instanceName: 'profile');
    } else {
      _scrollController = ScrollController();
      _ownsScrollController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsScrollController) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _triggerSelectionHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  Future<void> _sharePlayerCard(UserEntity user) async {
    _triggerSelectionHaptic();
    final code = user.referralCode?.trim() ?? '';
    final shareText = code.isNotEmpty
        ? 'Proud of my learning progress on Vowl! 🚀\n'
              'Use my invite code $code to unlock 100 Bonus Coins & VIP perks:\n'
              '${AppUrls.invite(code)}'
        : 'Proud of my learning progress on Vowl! 🚀\n'
              'Join me on Vowl to level up your English:\n'
              '${AppUrls.baseDomain}';

    try {
      await SocialShareRasterizer.captureAndShare(
        boundaryKey: _heroPassportKey,
        shareText: shareText,
        subject: 'My Vowl Player Passport',
      );
    } catch (_) {
      try {
        await SharePlus.instance.share(
          ShareParams(text: shareText, subject: 'My Vowl Player Passport'),
        );
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: BlocListener<ProfileBloc, ProfileState>(
        listenWhen: (prev, curr) =>
            (prev.isPhotoUploading != curr.isPhotoUploading &&
                !curr.isPhotoUploading) ||
            (curr.message != null && prev.message != curr.message),
        listener: (context, profileState) {
          if (!profileState.isPhotoUploading &&
              _pendingLocalPhotoPath != null) {
            setState(() {
              _pendingLocalPhotoPath = null;
            });
          }

          final msg = profileState.message;
          if (msg != null && msg.isNotEmpty) {
            final isSuccess =
                msg == 'profile.picture_updated' ||
                msg == 'profile.display_name_updated';
            final isError =
                msg.contains('error') ||
                msg.contains('failed') ||
                msg.contains('unreachable') ||
                msg.contains('invalid');

            if (isSuccess) {
              try {
                di.sl<HapticService>().success();
              } catch (_) {}
            } else if (isError) {
              try {
                di.sl<HapticService>().error();
              } catch (_) {}
            }

            final fallback = msg == 'profile.picture_updated'
                ? 'Profile photo updated successfully!'
                : msg == 'profile.display_name_updated'
                ? 'Display name updated successfully!'
                : isSuccess
                ? 'Updated successfully!'
                : 'Failed to update profile.';

            CustomSnackBar.show(
              context: context,
              message: context.tr(msg, fallback: fallback),
              type: isSuccess
                  ? CustomSnackBarType.success
                  : CustomSnackBarType.error,
            );

            context.read<ProfileBloc>().add(const ProfileClearMessage());
          }
        },
        child: BlocSelector<AuthBloc, AuthState, bool>(
          selector: (state) => state.status == AuthStatus.loggingOut,
          builder: (context, isLoggingOut) {
            return LoadingOverlay(
              isLoading: isLoggingOut,
              message: context.tr(
                'settings.signing_out_overlay',
                fallback: 'Signing out...',
              ),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final user = state.user;
                  if (user == null) {
                    return const ProfileShimmerLoading();
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<AuthBloc>().add(const AuthReloadUser());
                      await Future.delayed(const Duration(milliseconds: 500));
                    },
                    color: AppColors.indigo500,
                    displacement: 32.h,
                    child: Stack(
                      children: [
                        const MeshGradientBackground(showLetters: false),
                        CustomScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            // 1. Sleek Pinned App Bar with Settings & Share actions
                            _buildSliverAppBar(context, isDark, user),

                            // 2. Profile Content Body
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  top: 4.h,
                                  bottom:
                                      110.h +
                                      MediaQuery.paddingOf(context).bottom,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Hero Passport Card (Avatar + Active Mascot Companion)
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: AppSpacing.screen,
                                      ),
                                      child:
                                          BlocBuilder<
                                            ProfileBloc,
                                            ProfileState
                                          >(
                                            buildWhen: (prev, curr) =>
                                                prev.photoUrl !=
                                                    curr.photoUrl ||
                                                prev.photoUserId !=
                                                    curr.photoUserId ||
                                                prev.isPhotoUploading !=
                                                    curr.isPhotoUploading,
                                            builder: (context, profileState) {
                                              final immediatePhoto =
                                                  _pendingLocalPhotoPath ??
                                                  (profileState.isPhotoForUser(
                                                        user.id,
                                                      )
                                                      ? profileState.photoUrl
                                                      : null);
                                              final isUploading =
                                                  profileState
                                                      .isPhotoUploading ||
                                                  _pendingLocalPhotoPath !=
                                                      null;

                                              return ProfileHeader(
                                                user: user,
                                                immediatePhotoUrl:
                                                    immediatePhoto,
                                                isUploading: isUploading,
                                                repaintKey: _heroPassportKey,
                                                onEditName: () =>
                                                    _showEditNameSheet(
                                                      context,
                                                      user.displayName ?? '',
                                                    ),
                                                onEditPhoto: () =>
                                                    _showImageSourceSheet(
                                                      context,
                                                    ),
                                              );
                                            },
                                          ),
                                    ),
                                    SizedBox(height: 14.h),

                                    // Quick Action HUD Strip (Treasury, Streak, VIP Gift)
                                    ProfileQuickActionHud(user: user),
                                    SizedBox(height: 18.h),

                                    // Sticky Segmented Tabs
                                    ProfileSegmentedTabs(
                                      activeIndex: _activeTabIndex,
                                      onTabSelected: (index) {
                                        setState(() {
                                          _activeTabIndex = index;
                                        });
                                      },
                                    ),
                                    SizedBox(height: 16.h),

                                    // Tab Content Switcher with smooth transition (no cutter effect)
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      layoutBuilder:
                                          (currentChild, previousChildren) {
                                            return Stack(
                                              alignment: Alignment.topCenter,
                                              children: <Widget>[
                                                ...previousChildren,
                                                ?currentChild,
                                              ],
                                            );
                                          },
                                      transitionBuilder: (child, animation) {
                                        return FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0.0, 0.02),
                                              end: Offset.zero,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: _buildActiveTabContent(
                                        context,
                                        user,
                                        isDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(
    BuildContext context,
    bool isDark,
    UserEntity user,
  ) {
    final tokens = context.tokens;
    final barBg = Theme.of(context).scaffoldBackgroundColor;
    final borderColor = tokens.border;

    return SliverAppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      pinned: true,
      centerTitle: true,
      toolbarHeight: 50.h,
      leadingWidth: 70.w,
      automaticallyImplyLeading: false,
      flexibleSpace: Container(color: barBg.withValues(alpha: 0.95)),
      leading: Padding(
        padding: EdgeInsetsDirectional.only(start: AppSpacing.screen),
        child: Center(
          child: Semantics(
            button: true,
            label: context.tr('settings.title', fallback: 'Settings'),
            child: ScaleButton(
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.settingsRoute);
              },
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.black.withValues(alpha: 0.04),
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Center(
                  child: Icon(
                    Icons.settings_rounded,
                    size: 20.r,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      title: Text(
        context.tr('nav.profile', fallback: 'Profile'),
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 18.sp,
          fontWeight: FontWeight.w900,
          color: Theme.of(context).colorScheme.onSurface,
          letterSpacing: -0.5,
        ),
      ),
      actions: [
        Padding(
          padding: EdgeInsetsDirectional.only(end: AppSpacing.screen),
          child: Center(
            child: Semantics(
              button: true,
              label: context.tr('common.share', fallback: 'Share profile'),
              child: ScaleButton(
                onTap: () => _sharePlayerCard(user),
                child: Container(
                  width: 40.r,
                  height: 40.r,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.black.withValues(alpha: 0.04),
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 1.0),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.share_rounded,
                      size: 20.r,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveTabContent(
    BuildContext context,
    UserEntity user,
    bool isDark,
  ) {
    switch (_activeTabIndex) {
      case 0:
        return _buildJourneyTab(context, user);
      case 1:
        return _buildHallOfFameTab(context, user);
      case 2:
        return _buildVaultTab(context, user);
      default:
        return _buildJourneyTab(context, user);
    }
  }

  Widget _buildJourneyTab(BuildContext context, UserEntity user) {
    return KeyedSubtree(
      key: const ValueKey('tab_journey'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 1v1 Arena Combat Card (Surfacing Duel Wins, Losses, and Win Rate)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: ProfileArenaCard(user: user),
          ),
          SizedBox(height: 16.h),

          // 2. Adventure Bento Stats Grid
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: ProfileBentoStats(user: user),
          ),
          SizedBox(height: 16.h),

          // 3. Learning Report Feature Card
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: ProfileFeatureCard(
              iconContent: Icon(
                Icons.insights_rounded,
                color: Colors.white,
                size: 24.r,
              ),
              color: _LocalPalette.color059669, // WCAG AA Emerald 600
              shadowColor: const Color(0xFF047857),
              title: context.tr(
                'profile.learning_report',
                fallback: 'Learning Report',
              ),
              subtitle: context.tr(
                'profile.learning_report_subtitle',
                fallback: 'Weekly XP, mastery overview & quick resume.',
              ),
              onTap: () {
                _triggerSelectionHaptic();
                context.push(AppRouter.progressDashboardRoute);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHallOfFameTab(BuildContext context, UserEntity user) {
    return KeyedSubtree(
      key: const ValueKey('tab_hall_of_fame'),
      child: ProfileBadgesList(user: user),
    );
  }

  Widget _buildVaultTab(BuildContext context, UserEntity user) {
    return KeyedSubtree(
      key: const ValueKey('tab_vault'),
      child: ProfileVaultSection(user: user),
    );
  }

  void _showEditNameSheet(BuildContext context, String currentName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditNameSheetContent(currentName: currentName),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );

      if (pickedFile != null && mounted) {
        setState(() {
          _pendingLocalPhotoPath = pickedFile.path;
        });
        final croppedFile = await ImageUtils.cropToSquare(
          File(pickedFile.path),
          targetDimension: 512,
        );

        if (mounted) {
          setState(() {
            _pendingLocalPhotoPath = croppedFile.path;
          });
          context.read<ProfileBloc>().add(
            ProfileUpdatePictureRequested(croppedFile.path),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _pendingLocalPhotoPath = null;
        });
      }
      if (kDebugMode) {
        debugPrint('Error picking image: $e');
      }
    }
  }

  void _showImageSourceSheet(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight = AppTheme.isMidnight(context);
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          20.h,
          AppSpacing.screen,
          28.h,
        ),
        decoration: BoxDecoration(
          color: isMidnight
              ? AppColors.midnightSurface
              : (isDark ? AppColors.midnightNavy : Colors.white),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
          border: Border.all(color: tokens.border),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: tokens.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 24.h),
              Text(
                context.tr(
                  'profile.avatar_projection_title',
                  fallback: 'Avatar Projection',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                context.tr(
                  'profile.avatar_projection_subtitle',
                  fallback: 'Select a new avatar style.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 14.sp,
                  color: tokens.textSecondary,
                ),
              ),
              SizedBox(height: 28.h),
              Row(
                children: [
                  Expanded(
                    child: _buildSourceOption(
                      context: context,
                      icon: Icons.camera_rounded,
                      label: context.tr(
                        'profile.source_reality_label',
                        fallback: 'Reality',
                      ),
                      subtitle: context.tr(
                        'profile.source_reality_subtitle',
                        fallback: 'Camera',
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: _buildSourceOption(
                      context: context,
                      icon: Icons.image_search_rounded,
                      label: context.tr(
                        'profile.source_memory_label',
                        fallback: 'Memory',
                      ),
                      subtitle: context.tr(
                        'profile.source_memory_subtitle',
                        fallback: 'Gallery',
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h + MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceOption({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Semantics(
      button: true,
      label: '$label, $subtitle',
      child: ScaleButton(
        onTap: onTap,
        child: GlassTile(
          borderRadius: BorderRadius.circular(22.r),
          padding: EdgeInsets.symmetric(vertical: 26.h, horizontal: 10.w),
          blur: 0,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: accentInk.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accentInk, size: 30.r),
                ),
                SizedBox(height: 14.h),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditNameSheetContent extends StatefulWidget {
  final String currentName;

  const _EditNameSheetContent({required this.currentName});

  @override
  State<_EditNameSheetContent> createState() => _EditNameSheetContentState();
}

class _EditNameSheetContentState extends State<_EditNameSheetContent> {
  static const int _minNameLength = 2;
  static const int _maxNameLength = 20;

  late final TextEditingController _nameController;
  late final FocusNode _focusNode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _focusNode = FocusNode();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitName() {
    final normalized = _nameController.text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final newName = normalized.characters.length > _maxNameLength
        ? normalized.characters.take(_maxNameLength).toString().trimRight()
        : normalized;

    if (newName.characters.length < _minNameLength) {
      setState(() {
        _errorText = context.tr(
          'auth.validation_name_too_short',
          fallback: 'Name is too short',
        );
      });
      return;
    }

    if (newName != widget.currentName.trim()) {
      context.read<ProfileBloc>().add(
        ProfileUpdateDisplayNameRequested(newName),
      );
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight = AppTheme.isMidnight(context);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Container(
      padding: EdgeInsets.only(
        bottom: math.max(
          MediaQuery.viewInsetsOf(context).bottom,
          MediaQuery.paddingOf(context).bottom,
        ),
      ),
      decoration: BoxDecoration(
        color: isMidnight
            ? AppColors.midnightSurface
            : (isDark ? AppColors.midnightNavy : Colors.white),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        border: Border.all(color: tokens.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 12.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: tokens.textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                16.h,
                AppSpacing.screen,
                24.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'profile.update_identity_title',
                      fallback: 'Update Identity',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    context.tr(
                      'profile.update_identity_subtitle',
                      fallback: 'Change your display name and avatar.',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      color: tokens.textSecondary,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _nameController,
                    builder: (context, value, _) {
                      final charCount = value.text.characters.length;
                      final isAtLimit = charCount >= _maxNameLength;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: _errorText != null
                                    ? AppColors.rose500
                                    : tokens.border,
                              ),
                            ),
                            child: TextField(
                              controller: _nameController,
                              focusNode: _focusNode,
                              autocorrect: false,
                              enableSuggestions: true,
                              keyboardType: TextInputType.name,
                              autofillHints: const [AutofillHints.name],
                              textInputAction: TextInputAction.done,
                              maxLength: _maxNameLength,
                              maxLengthEnforcement:
                                  MaxLengthEnforcement.enforced,
                              textCapitalization: TextCapitalization.words,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              onChanged: (_) {
                                if (_errorText != null) {
                                  setState(() => _errorText = null);
                                }
                              },
                              onSubmitted: (_) => _submitName(),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r"[\p{L}\s\-']", unicode: true),
                                ),
                              ],
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'profile.enter_new_name_hint',
                                  fallback: 'Enter new name',
                                ),
                                hintStyle: TextStyle(
                                  fontFamily: 'Outfit',
                                  color: tokens.textSecondary,
                                ),
                                suffixIcon: value.text.isNotEmpty
                                    ? IconButton(
                                        tooltip: context.tr(
                                          'common.clear',
                                          fallback: 'Clear',
                                        ),
                                        icon: Icon(
                                          Icons.close_rounded,
                                          size: 18.r,
                                          color: tokens.textSecondary,
                                        ),
                                        onPressed: () {
                                          _nameController.clear();
                                          if (_errorText != null) {
                                            setState(() => _errorText = null);
                                          }
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                counterText: '',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 20.w,
                                  vertical: 18.h,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6.w),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _errorText != null
                                      ? Text(
                                          _errorText!,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.rose500,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                Text(
                                  '$charCount/$_maxNameLength',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: (_errorText != null || isAtLimit)
                                        ? (isDark
                                              ? AppColors.amber400
                                              : AppColors.amber600)
                                        : tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: 20.h),
                  Semantics(
                    button: true,
                    label: context.tr(
                      'profile.save_changes_button',
                      fallback: 'Save Changes',
                    ),
                    child: ScaleButton(
                      onTap: _submitName,
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.indigo600,
                              _LocalPalette.color4f46e5,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20.r),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.indigo500.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            context.tr(
                              'profile.save_changes_button',
                              fallback: 'Save Changes',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// Loading placeholder screen displayed while user profile data is being loaded.
class ProfileShimmerLoading extends StatelessWidget {
  /// Creates a [ProfileShimmerLoading] placeholder.
  const ProfileShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final borderColor = tokens.border;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 8.h),
              // AppBar skeleton (Settings, Profile title, Share)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerLoading.circular(width: 40.r, height: 40.r),
                  ShimmerLoading.rounded(
                    width: 82.w,
                    height: 22.h,
                    borderRadius: 8,
                  ),
                  ShimmerLoading.circular(width: 40.r, height: 40.r),
                ],
              ),
              SizedBox(height: 16.h),

              // Hero Passport Card skeleton
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(
                          width: 132.w,
                          height: 26.h,
                          borderRadius: 12,
                        ),
                        ShimmerLoading.rounded(
                          width: 86.w,
                          height: 30.h,
                          borderRadius: 12,
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    ShimmerLoading.circular(width: 72.r, height: 72.r),
                    SizedBox(height: 14.h),
                    ShimmerLoading.rounded(
                      width: 176.w,
                      height: 36.h,
                      borderRadius: 16,
                    ),
                    SizedBox(height: 18.h),
                    ShimmerLoading.rounded(
                      width: double.infinity,
                      height: 6.h,
                      borderRadius: 6,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),

              // 4-Pod Quick Action HUD skeleton
              Row(
                children: [
                  for (int i = 0; i < 4; i++) ...[
                    Expanded(
                      child: ShimmerLoading.rounded(
                        width: double.infinity,
                        height: 42.h,
                        borderRadius: 16,
                      ),
                    ),
                    if (i < 3) SizedBox(width: 6.w),
                  ],
                ],
              ),
              SizedBox(height: 18.h),

              // Segmented Tabs skeleton
              ShimmerLoading.rounded(
                width: double.infinity,
                height: 46.h,
                borderRadius: 22,
              ),
              SizedBox(height: 16.h),

              // Arena Card skeleton
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ShimmerLoading.rounded(
                          width: 40.r,
                          height: 40.r,
                          borderRadius: 14,
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerLoading.rounded(
                                width: 100.w,
                                height: 11.h,
                                borderRadius: 4,
                              ),
                              SizedBox(height: 6.h),
                              ShimmerLoading.rounded(
                                width: 156.w,
                                height: 17.h,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),
                    ShimmerLoading.rounded(
                      width: double.infinity,
                      height: 54.h,
                      borderRadius: 16,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),

              // Level Bento Card skeleton
              ShimmerLoading.rounded(
                width: double.infinity,
                height: 92.h,
                borderRadius: 24,
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }
}

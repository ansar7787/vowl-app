import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/image_utils.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/profile/presentation/utils/profile_share_helper.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_account_directory.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_activity_pair.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_bento_header.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_hud_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_identity_sheets.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_learning_matrix.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_passport_card.dart';
import 'package:vowl/features/profile/presentation/widgets/profile_shimmer_loading.dart';

export 'package:vowl/features/profile/presentation/widgets/profile_shimmer_loading.dart';

/// Clean-Slate 2027 Swiss Bento Profile Hub (`/profile`, Zero Sub-Tabs) (`<= 240` lines).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _heroPassportKey = GlobalKey();
  late final ScrollController _scrollController;
  bool _ownsScrollController = false;
  String? _pendingLocalPhotoPath;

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
    if (_ownsScrollController) _scrollController.dispose();
    super.dispose();
  }

  void _haptic({bool success = false, bool error = false}) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      final h = di.sl<HapticService>();
      if (success) {
        h.success();
      } else if (error) {
        h.error();
      } else {
        h.selection();
      }
    } catch (_) {}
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
        setState(() => _pendingLocalPhotoPath = pickedFile.path);
        final cropped = await ImageUtils.cropToSquare(
          File(pickedFile.path),
          targetDimension: 512,
        );
        if (mounted) {
          setState(() => _pendingLocalPhotoPath = cropped.path);
          context.read<ProfileBloc>().add(
            ProfileUpdatePictureRequested(cropped.path),
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => _pendingLocalPhotoPath = null);
      if (kDebugMode) debugPrint('Error picking profile image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigoAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocListener<ProfileBloc, ProfileState>(
        listenWhen: (prev, curr) =>
            (prev.isPhotoUploading != curr.isPhotoUploading &&
                !curr.isPhotoUploading) ||
            (curr.message != null && prev.message != curr.message),
        listener: (context, profileState) {
          if (!profileState.isPhotoUploading && _pendingLocalPhotoPath != null) {
            setState(() => _pendingLocalPhotoPath = null);
          }
          final msg = profileState.message;
          if (msg != null && msg.isNotEmpty) {
            final isSuccess =
                msg == 'profile.picture_updated' ||
                msg == 'profile.display_name_updated';
            _haptic(success: isSuccess, error: !isSuccess);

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
            return Stack(
              children: [
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    if (state.status == AuthStatus.unknown &&
                        state.user == null) {
                      return const ProfileShimmerLoading();
                    }
                    final user = state.user;
                    if (user == null) return const HomeLoadErrorView();

                    final bottomClearance =
                        MediaQuery.paddingOf(context).bottom + 24.0;

                    return SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          ProfileBentoHeader(
                            user: user,
                            onShare: () => ProfileShareHelper.sharePassport(
                              boundaryKey: _heroPassportKey,
                              user: user,
                            ),
                          ),
                          Expanded(
                            child: RefreshIndicator(
                              color: indigoAccent,
                              backgroundColor: tokens.surface,
                              onRefresh: () async {
                                _haptic();
                                context.read<AuthBloc>().add(const AuthReloadUser());
                                await Future<void>.delayed(const Duration(milliseconds: 350));
                              },
                              child: CustomScrollView(
                                controller: _scrollController,
                                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                slivers: [
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
                                    sliver: SliverList.list(
                                      children: [
                                        BlocBuilder<ProfileBloc, ProfileState>(
                                          buildWhen: (prev, curr) =>
                                              prev.photoUrl != curr.photoUrl ||
                                              prev.photoUserId != curr.photoUserId ||
                                              prev.isPhotoUploading != curr.isPhotoUploading,
                                          builder: (context, pState) {
                                            final immediate = _pendingLocalPhotoPath ??
                                                (pState.isPhotoForUser(user.id) ? pState.photoUrl : null);
                                            return ProfilePassportCard(
                                              user: user,
                                              immediatePhotoUrl: immediate,
                                              isUploading: pState.isPhotoUploading || _pendingLocalPhotoPath != null,
                                              repaintKey: _heroPassportKey,
                                              onHaptic: _haptic,
                                              onEditName: () => ProfileIdentitySheets.showEditNameSheet(
                                                context: context,
                                                currentName: user.displayName ?? '',
                                              ),
                                              onEditPhoto: () => ProfileIdentitySheets.showImageSourceSheet(
                                                context: context,
                                                onPickSource: _pickImage,
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 10),
                                        ProfileHudMatrix(user: user),
                                        const SizedBox(height: 10),
                                        ProfileLearningMatrix(user: user, onHaptic: _haptic),
                                        const SizedBox(height: 10),
                                        ProfileActivityPair(user: user, onHaptic: _haptic),
                                        const SizedBox(height: 10),
                                        ProfileAccountDirectory(user: user, onHaptic: _haptic),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (isLoggingOut)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black45,
                      alignment: Alignment.center,
                      child: VowlBentoCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: indigoAccent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              context.tr(
                                'settings.signing_out_overlay',
                                fallback: 'Signing out...',
                              ),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/home/presentation/utils/nest_action_helper.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/buddy_studio_stage_card.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/mascot_bento_header.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/nest_catalog_grid.dart';

/// Clean Swiss Bento Companion Studio (`/vowl-mascot`) keeping your live
/// Buddy Stage pinned above the catalog on standard phones so outfits update
/// live in place without scrolling back up.
class VowlMascotScreen extends StatefulWidget {
  const VowlMascotScreen({super.key});

  @override
  State<VowlMascotScreen> createState() => _VowlMascotScreenState();
}

class _VowlMascotScreenState extends State<VowlMascotScreen> {
  final ValueNotifier<int> _activeTabIndex = ValueNotifier(0);
  final ValueNotifier<String> _previewEmotion = ValueNotifier('neutral');
  final ValueNotifier<AccessorySlot?> _selectedSlotFilter = ValueNotifier(null);
  final ValueNotifier<String?> _processingItemId = ValueNotifier(null);
  late final HapticService _hapticService;
  Timer? _safetyTimer;
  String? _lastPrecachedSignature;

  static const List<String> _emotionCycle = [
    'neutral',
    'happy',
    'thinking',
    'worried',
    'closed',
  ];

  @override
  void initState() {
    super.initState();
    _hapticService = di.sl<HapticService>();
    BuddyAvatar.precacheShopCatalog();
  }

  void _cycleEmotion() {
    _hapticService.selection();
    final idx = _emotionCycle.indexOf(_previewEmotion.value);
    _previewEmotion.value = _emotionCycle[(idx + 1) % _emotionCycle.length];
  }

  void _startSafetyTimeout(String itemId) {
    _safetyTimer?.cancel();
    _safetyTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _processingItemId.value == itemId) {
        _processingItemId.value = null;
      }
    });
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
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

  void _onProfileChanged(BuildContext context, ProfileState state) {
    if (mounted) _processingItemId.value = null;
    if (state.lastPurchaseType == null) {
      if (state.message != null && state.message!.isNotEmpty) {
        _hapticService.error();
        NestActionHelper.showSnackbar(context, state.message!, false);
      }
      return;
    }

    if (state.lastPurchaseSuccess == true) {
      _hapticService.success();
      NestActionHelper.showSnackbar(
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
      NestActionHelper.showSnackbar(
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
  }

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;

    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, curr) =>
          (curr.lastPurchaseType != null &&
              curr.lastPurchaseType != prev.lastPurchaseType) ||
          (prev.isLoading && !curr.isLoading),
      listener: _onProfileChanged,
      child: BlocSelector<AuthBloc, AuthState, UserEntity?>(
        selector: (state) => state.user,
        builder: (context, user) {
          if (user == null) {
            return Scaffold(
              backgroundColor: bg,
              resizeToAvoidBottomInset: false,
              body: const SafeArea(child: HomeShimmerLoading()),
            );
          }

          _precacheActiveCompanion(user);
          final size = MediaQuery.sizeOf(context);
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final pinStudio = size.height >= 640 && textScale < 1.35;

          return Scaffold(
            backgroundColor: bg,
            resizeToAvoidBottomInset: false,
            body: SafeArea(
              bottom: false,
              child: ValueListenableBuilder<int>(
                valueListenable: _activeTabIndex,
                builder: (context, activeTabIndex, _) => ValueListenableBuilder<String?>(
                  valueListenable: _processingItemId,
                  builder: (context, processingId, _) => ValueListenableBuilder<String>(
                    valueListenable: _previewEmotion,
                    builder: (context, previewEmotion, _) => ValueListenableBuilder<AccessorySlot?>(
                      valueListenable: _selectedSlotFilter,
                      builder: (context, selectedSlot, _) {
                        final header = MascotBentoHeader(
                          user: user,
                          activeTabIndex: activeTabIndex,
                          hapticService: _hapticService,
                          onTabChanged: (i) => _activeTabIndex.value = i,
                        );
                        final stage = Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: BuddyStudioStageCard(
                            user: user,
                            previewEmotion: previewEmotion,
                            onCycleEmotion: _cycleEmotion,
                            onRenameTap: () => NestActionHelper.openRenameDialog(
                              context,
                              user,
                              _hapticService,
                            ),
                            onResetLook: () =>
                                NestActionHelper.unequipAllAccessories(
                                  context,
                                  user: user,
                                  hapticService: _hapticService,
                                  processingItemId: _processingItemId,
                                  startSafetyTimeout: _startSafetyTimeout,
                                ),
                            onSlotTap: (slot, equippedId) =>
                                NestActionHelper.handleWardrobeSlotTap(
                                  context,
                                  user: user,
                                  slot: slot,
                                  equippedId: equippedId,
                                  hapticService: _hapticService,
                                  processingItemId: _processingItemId,
                                  selectedSlotFilter: _selectedSlotFilter,
                                  activeTabIndex: _activeTabIndex,
                                  startSafetyTimeout: _startSafetyTimeout,
                                ),
                          ),
                        );
                        final catalog = Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                          child: NestCatalogGrid(
                            user: user,
                            activeTabIndex: activeTabIndex,
                            selectedSlot: selectedSlot,
                            processingId: processingId,
                            hapticService: _hapticService,
                            onMascotTap: (id, isOwned, price) =>
                                NestActionHelper.handleMascotTap(
                                  context,
                                  user: user,
                                  id: id,
                                  isOwned: isOwned,
                                  price: price,
                                  hapticService: _hapticService,
                                  processingItemId: _processingItemId,
                                  startSafetyTimeout: _startSafetyTimeout,
                                ),
                            onSlotFilterChanged: (s) =>
                                _selectedSlotFilter.value = s,
                            onAccessoryActionTap: (
                              id,
                              price,
                              slot,
                              isOwned,
                              isEquipped,
                            ) => NestActionHelper.handleAccessoryActionTap(
                              context,
                              user: user,
                              id: id,
                              price: price,
                              slot: slot,
                              isOwned: isOwned,
                              isEquipped: isEquipped,
                              hapticService: _hapticService,
                              processingItemId: _processingItemId,
                              startSafetyTimeout: _startSafetyTimeout,
                            ),
                          ),
                        );

                        if (pinStudio) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              header,
                              stage,
                              Expanded(
                                child: SingleChildScrollView(child: catalog),
                              ),
                            ],
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header,
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [stage, catalog],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

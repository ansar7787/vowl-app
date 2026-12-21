import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';

/// Stateless interaction and feedback handlers shared across Vowl Nest.
class NestActionHelper {
  NestActionHelper._();

  static void showSnackbar(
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

  static Future<void> openRenameDialog(
    BuildContext context,
    UserEntity user,
    HapticService hapticService,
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
      await hapticService.success();
    } catch (_) {}
    if (!context.mounted) return;
    showSnackbar(
      context,
      context.tr(
        'vowl_mascot.buddy_renamed_toast',
        fallback: 'Buddy name updated!',
      ),
      true,
    );
  }

  static void unequipAllAccessories(
    BuildContext context, {
    required UserEntity user,
    required HapticService hapticService,
    required ValueNotifier<String?> processingItemId,
    required void Function(String itemId) startSafetyTimeout,
  }) {
    final equipped = user.effectiveEquippedAccessories;
    if (equipped.isEmpty || processingItemId.value != null) return;
    final tokenId = equipped.values.first;
    processingItemId.value = tokenId;
    hapticService.selection();
    context.read<ProfileBloc>().add(const ProfileEquipVowlAccessoryRequested(null));
    startSafetyTimeout(tokenId);
  }

  static void handleWardrobeSlotTap(
    BuildContext context, {
    required UserEntity user,
    required AccessorySlot slot,
    required String? equippedId,
    required HapticService hapticService,
    required ValueNotifier<String?> processingItemId,
    required ValueNotifier<AccessorySlot?> selectedSlotFilter,
    required ValueNotifier<int> activeTabIndex,
    required void Function(String itemId) startSafetyTimeout,
  }) {
    if (equippedId != null) {
      if (processingItemId.value != null) return;
      processingItemId.value = equippedId;
      hapticService.selection();
      final equipped = user.effectiveEquippedAccessories;
      context.read<ProfileBloc>().add(
        equipped.length <= 1
            ? const ProfileEquipVowlAccessoryRequested(null)
            : ProfileEquipVowlAccessoryRequested(null, slot: slot),
      );
      startSafetyTimeout(equippedId);
      return;
    }

    final ownedForSlot = user.vowlOwnedAccessories
        .where(
          (id) =>
              VowlAssets.hasAccessory(id) &&
              VowlAssets.getAccessorySlot(id) == slot,
        )
        .toList();

    hapticService.selection();
    if (ownedForSlot.length == 1) {
      if (processingItemId.value != null) return;
      final itemId = ownedForSlot.first;
      processingItemId.value = itemId;
      context.read<ProfileBloc>().add(ProfileEquipVowlAccessoryRequested(itemId));
      startSafetyTimeout(itemId);
    } else {
      selectedSlotFilter.value = slot;
      activeTabIndex.value = 1;
    }
  }

  static void handleMascotTap(
    BuildContext context, {
    required UserEntity user,
    required String id,
    required bool isOwned,
    required int price,
    required HapticService hapticService,
    required ValueNotifier<String?> processingItemId,
    required void Function(String itemId) startSafetyTimeout,
  }) {
    if (processingItemId.value != null) return;
    final canAfford = isOwned || user.coins >= price;

    if (isOwned) {
      processingItemId.value = id;
      hapticService.light();
      context.read<ProfileBloc>().add(ProfileUpdateVowlMascotRequested(id));
      startSafetyTimeout(id);
    } else if (canAfford) {
      processingItemId.value = id;
      hapticService.light();
      context.read<ProfileBloc>().add(ProfileBuyVowlMascotRequested(id, price));
      startSafetyTimeout(id);
    } else {
      final shortage = price - user.coins;
      hapticService.error();
      showSnackbar(
        context,
        context.tr(
          'vowl_mascot.feedback_insufficient_coins_mascot',
          fallback: 'Need $shortage more Coins to unlock this buddy.',
        ),
        false,
      );
    }
  }

  static void handleAccessoryActionTap(
    BuildContext context, {
    required UserEntity user,
    required String id,
    required int price,
    required AccessorySlot slot,
    required bool isOwned,
    required bool isEquipped,
    required HapticService hapticService,
    required ValueNotifier<String?> processingItemId,
    required void Function(String itemId) startSafetyTimeout,
  }) {
    if (processingItemId.value != null) return;
    final equipped = user.effectiveEquippedAccessories;

    if (isOwned) {
      processingItemId.value = id;
      hapticService.selection();
      context.read<ProfileBloc>().add(
        isEquipped
            ? (equipped.length <= 1
                  ? const ProfileEquipVowlAccessoryRequested(null)
                  : ProfileEquipVowlAccessoryRequested(null, slot: slot))
            : ProfileEquipVowlAccessoryRequested(id),
      );
      startSafetyTimeout(id);
      return;
    }

    if (user.coins >= price) {
      processingItemId.value = id;
      hapticService.selection();
      context.read<ProfileBloc>().add(
        ProfileBuyVowlAccessoryRequested(id, price),
      );
      startSafetyTimeout(id);
    } else {
      final shortage = price - user.coins;
      hapticService.error();
      showSnackbar(
        context,
        context.tr(
          'vowl_mascot.feedback_insufficient_coins_accessory',
          fallback: 'Need $shortage more Coins to unlock this accessory.',
        ),
        false,
      );
    }
  }
}

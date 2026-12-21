import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/features/translation/presentation/bloc/translation_bloc.dart';

/// Offline/online pack management helpers for [LanguageSelectionBottomSheet].
abstract final class LanguageSelectionHelper {
  static Future<bool> ensureOnline(BuildContext context) async {
    if (!di.sl.isRegistered<NetworkInfo>()) return true;
    final online = await di.sl<NetworkInfo>().isConnected;
    if (!online && context.mounted) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'translation.network_required',
          fallback: 'Internet connection required to download offline packs.',
        ),
        type: CustomSnackBarType.error,
      );
    }
    return online;
  }

  static Future<bool> downloadPack(
    BuildContext context,
    TranslationService service,
    String lang,
  ) async {
    if (service.downloadingProgressNotifier.value.containsKey(lang)) {
      return false;
    }
    if (!context.mounted || !await ensureOnline(context)) return false;
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    final ok = await service.downloadLanguage(lang);
    if (!ok && context.mounted) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'translation.download_failed',
          fallback: 'Could not download $lang. Please try again.',
          args: [lang],
        ),
        type: CustomSnackBarType.error,
      );
    }
    return ok;
  }

  static Future<void> applyLanguageSelection(
    BuildContext context,
    TranslationService service, {
    required String lang,
    required bool isSource,
    ValueChanged<String>? onSelected,
  }) async {
    final downloaded = service.downloadedLanguagesNotifier.value;
    if (!downloaded.contains(lang)) {
      final ok = await downloadPack(context, service, lang);
      if (!ok || !context.mounted) return;
    }
    final targetEnum = TranslationService.supportedLanguages[lang];
    if (targetEnum != null) {
      if (isSource) {
        await service.setSourceLanguage(targetEnum);
      } else {
        await service.setTargetLanguage(targetEnum);
      }
    }
    if (!context.mounted) return;
    try {
      final bloc = context.read<TranslationBloc>();
      bloc.add(
        isSource
            ? TranslationSourceLanguageChanged(lang)
            : TranslationLanguageChanged(lang),
      );
    } catch (_) {}
    onSelected?.call(lang);
    if (context.mounted) Navigator.of(context).pop(lang);
  }

  static Future<void> confirmAndDeletePack(
    BuildContext context,
    TranslationService service,
    String lang,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          context.tr('translation.delete_pack_title', fallback: 'Remove offline pack?'),
        ),
        content: Text(
          context.tr(
            'translation.delete_pack_desc',
            fallback: 'You can re-download $lang anytime when online.',
            args: [lang],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.tr('common.cancel', fallback: 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.tr('common.remove', fallback: 'Remove')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await service.deleteLanguageModel(lang);
    if (!context.mounted) return;
    try {
      context.read<TranslationBloc>().add(TranslationModelDeleted(lang));
    } catch (_) {}
  }
}

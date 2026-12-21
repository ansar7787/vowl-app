import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento modal sheet tracking offline language-pack downloads.
class TranslationDownloadSheet extends StatefulWidget {
  final Future<void> downloadTask;

  const TranslationDownloadSheet({super.key, required this.downloadTask});

  static Future<void> show(BuildContext context, Future<void> task) async {
    await TtsSpeakerButtonWidget.stopAll();
    if (!context.mounted) return;

    if (di.sl.isRegistered<NetworkInfo>()) {
      final isOnline = await di.sl<NetworkInfo>().isConnected;
      if (!isOnline) {
        if (context.mounted) {
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'translation.network_required',
              fallback: 'Internet connection required to download offline packs.',
            ),
            type: CustomSnackBarType.error,
          );
        }
        return;
      }
    }

    if (!context.mounted) return;

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TranslationDownloadSheet(downloadTask: task),
    );
  }

  @override
  State<TranslationDownloadSheet> createState() => _TranslationDownloadSheetState();
}

class _TranslationDownloadSheetState extends State<TranslationDownloadSheet> {
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> _isFinished = ValueNotifier<bool>(false);
  String? _errorText;
  Timer? _progressTimer;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!mounted || _isFinished.value) return;
      if (_progress.value < 0.65) {
        _progress.value += 0.03;
      } else if (_progress.value < 0.94) {
        _progress.value += 0.008;
      }
    });
    _awaitDownloadTask();
  }

  Future<void> _awaitDownloadTask() async {
    try {
      await widget.downloadTask;
      if (!mounted) return;
      _progressTimer?.cancel();
      _progress.value = 1.0;
      _isFinished.value = true;
      _closeTimer = Timer(const Duration(milliseconds: 350), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    } catch (_) {
      if (!mounted) return;
      _progressTimer?.cancel();
      setState(() {
        _errorText = context.tr(
          'translation.download_failed',
          fallback: 'Download could not complete. Please check your connection.',
        );
      });
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _closeTimer?.cancel();
    _progress.dispose();
    _isFinished.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark ? AppColors.emerald400 : AppColors.emerald600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: ValueListenableBuilder<bool>(
            valueListenable: _isFinished,
            builder: (context, finished, _) {
              final hasError = _errorText != null;
              final statusColor = hasError ? tokens.error : (finished ? emerald : indigo);
              final statusIcon = hasError
                  ? Icons.error_outline_rounded
                  : (finished ? Icons.check_circle_rounded : Icons.downloading_rounded);

              return ValueListenableBuilder<double>(
                valueListenable: _progress,
                builder: (context, pct, _) {
                  final percentInt = (pct.clamp(0.0, 1.0) * 100).round();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(statusIcon, size: 22, color: statusColor),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasError
                                      ? context.tr('common.error', fallback: 'Download Failed')
                                      : (finished
                                            ? context.tr('translation.pack_ready', fallback: 'Offline Pack Ready')
                                            : context.tr('translation.downloading_pack', fallback: 'Downloading Offline Pack')),
                                  softWrap: true,
                                  style: textTheme.titleMedium?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _errorText ??
                                      context.tr(
                                        'translation.download_pack_desc',
                                        fallback: 'Saving language pack for offline use.',
                                      ),
                                  softWrap: true,
                                  style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          if (!hasError) ...[
                            const SizedBox(width: 8),
                            Text(
                              '$percentInt%',
                              style: textTheme.labelLarge?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w900,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: hasError ? 0.0 : pct.clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: tokens.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                        ),
                      ),
                      if (hasError) ...[
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            context.tr('common.close', fallback: 'Close'),
                            style: textTheme.labelLarge?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

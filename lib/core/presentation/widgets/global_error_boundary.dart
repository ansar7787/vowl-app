import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Global widget-tree error boundary.
///
/// Intercepts [ErrorWidget.builder] to present a Clean-White Swiss Bento
/// recovery screen with optional error detail copying using pure native `dp`.
class GlobalErrorBoundary extends StatefulWidget {
  final Widget child;

  const GlobalErrorBoundary({super.key, required this.child});

  @override
  State<GlobalErrorBoundary> createState() => _GlobalErrorBoundaryState();
}

class _GlobalErrorBoundaryState extends State<GlobalErrorBoundary> {
  bool _hasError = false;
  String _errorMessage = '';
  late ErrorWidgetBuilder _originalErrorBuilder;
  final ValueNotifier<int> _stateHash = ValueNotifier(0);

  void _updateState() {
    if (mounted) _stateHash.value++;
  }

  @override
  void initState() {
    super.initState();
    _originalErrorBuilder = ErrorWidget.builder;
    ErrorWidget.builder = (FlutterErrorDetails details) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_hasError) {
          _hasError = true;
          _errorMessage = details.exceptionAsString();
          _updateState();
        }
      });
      return const _MinimalErrorFallback();
    };
  }

  @override
  void dispose() {
    _stateHash.dispose();
    ErrorWidget.builder = _originalErrorBuilder;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _stateHash,
      builder: (context, _, child) {
        if (_hasError) {
          return _FullErrorScreen(
            errorMessage: _errorMessage,
            onRetry: () {
              if (!mounted) return;
              _hasError = false;
              _errorMessage = '';
              _updateState();
            },
          );
        }
        return widget.child;
      },
    );
  }
}

class _MinimalErrorFallback extends StatelessWidget {
  const _MinimalErrorFallback();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _FullErrorScreen extends StatefulWidget {
  final String errorMessage;
  final VoidCallback onRetry;

  const _FullErrorScreen({
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  State<_FullErrorScreen> createState() => _FullErrorScreenState();
}

class _FullErrorScreenState extends State<_FullErrorScreen> {
  bool _copied = false;

  Future<void> _copyError() async {
    await Clipboard.setData(ClipboardData(text: widget.errorMessage));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tokens = theme.extension<AppColorTokens>() ??
        (isDark ? AppColorTokens.dark : AppColorTokens.light);
    final textTheme = theme.textTheme;
    final trimmed = widget.errorMessage.trim();
    final preview = trimmed.length > 140
        ? '${trimmed.substring(0, 140)}…'
        : trimmed;
    final errorAccent = tokens.error;
    final title = context.tr(
      'error.system_anomaly',
      fallback: 'Something went wrong',
    );
    final description = context.tr(
      'error.system_anomaly_description',
      fallback:
          'This view ran into an unexpected issue. Your learning progress is safe.',
    );
    final returnLabel = context.tr(
      'error.return_to_base',
      fallback: 'Return to Base',
    );

    return Semantics(
      label: title,
      child: Scaffold(
        backgroundColor: tokens.surfaceDim,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight.isFinite
                        ? (constraints.maxHeight - 48).clamp(0.0, 2000.0)
                        : 300.0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: VowlBentoCard(
                        borderRadius: 18,
                        backgroundColor: tokens.surface,
                        borderColor: tokens.border,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: tokens.errorContainer,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: errorAccent.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.error_outline_rounded,
                                    color: errorAccent,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    title,
                                    softWrap: true,
                                    style: textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              description,
                              softWrap: true,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            if (preview.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: tokens.bentoCompartment,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: tokens.border),
                                ),
                                child: Text(
                                  preview,
                                  softWrap: true,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: errorAccent,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            VowlBentoButton(
                              label: returnLabel,
                              backgroundColor: AppColors.indigo600,
                              onTap: widget.onRetry,
                            ),
                            if (trimmed.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              VowlBentoButton(
                                label: _copied
                                    ? context.tr(
                                        'common.copied',
                                        fallback: 'Details Copied',
                                      )
                                    : context.tr(
                                        'error.copy_details',
                                        fallback: 'Copy Error Details',
                                      ),
                                backgroundColor: tokens.surface,
                                foregroundColor: tokens.textPrimary,
                                borderColor: tokens.border,
                                onTap: _copyError,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

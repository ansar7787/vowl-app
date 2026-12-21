import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Early-boot Swiss Bento security alert shown before main `MaterialApp`
/// when a rooted or jailbroken device is detected.
class InsecureDeviceScreen extends StatelessWidget {
  const InsecureDeviceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens =
        Theme.of(context).extension<AppColorTokens>() ?? AppColorTokens.dark;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (ctx, child) {
        SystemChrome.setSystemUIOverlayStyle(
          AppTheme.systemUiOverlayStyle(isDark: true),
        );
        return child ?? const SizedBox.shrink();
      },
      home: Builder(
        builder: (innerCtx) {
          final textTheme = Theme.of(innerCtx).textTheme;
          return Scaffold(
            backgroundColor: Theme.of(innerCtx).scaffoldBackgroundColor,
            body: SafeArea(
              child: Semantics(
                liveRegion: true,
                label: 'Security alert: this device is not supported',
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 48).clamp(
                            0.0,
                            double.infinity,
                          ),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Container(
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: tokens.error.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color: tokens.error.withValues(alpha: 0.14),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.security_rounded,
                                      color: tokens.error,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'Device Security Check Failed',
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Vowl cannot run on rooted or jailbroken devices to protect the learning economy and account integrity.',
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: tokens.textSecondary,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Please use a standard unmodified device to continue.',
                                    textAlign: TextAlign.center,
                                    softWrap: true,
                                    style: textTheme.labelLarge?.copyWith(
                                      color: tokens.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
        },
      ),
    );
  }
}

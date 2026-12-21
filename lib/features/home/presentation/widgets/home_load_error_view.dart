import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Fallback error view rendered on `HomeScreen` when initial user reload fails.
class HomeLoadErrorView extends StatelessWidget {
  final String? message;
  final bool isUnauthenticated;
  final VoidCallback? onRetry;

  const HomeLoadErrorView({
    super.key,
    this.message,
    this.isUnauthenticated = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = colorScheme.primary;
    final displayMessage = isUnauthenticated
        ? context.tr(
            'home.session_expired',
            fallback: 'Session unavailable. Please reload or sign in again.',
          )
        : context.tr('common.error', fallback: 'Something went wrong');

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isUnauthenticated
                    ? Icons.person_off_rounded
                    : Icons.cloud_off_rounded,
                size: 48,
                color: tokens.textSecondary,
              ),
              const SizedBox(height: 16),
              Text(
                displayMessage,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed:
                    onRetry ??
                    () => context.read<AuthBloc>().add(const AuthReloadUser()),
                icon: Icon(Icons.refresh, color: indigoAccent),
                label: Text(
                  context.tr('games.try_again', fallback: 'Try Again'),
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: indigoAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

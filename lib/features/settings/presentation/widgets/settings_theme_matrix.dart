import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

enum _VowlThemeChoice { light, dark, midnight, system }

/// Clean-White Swiss Bento flat 2x2 hairline theme selector matrix (`<= 235` lines).
class SettingsThemeMatrix extends StatelessWidget {
  const SettingsThemeMatrix({super.key});

  void _hapticSelect() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
    } catch (_) {}
  }

  _VowlThemeChoice _activeChoice(ThemeState state) {
    if (state.isSystem) return _VowlThemeChoice.system;
    if (state.isDark && state.isMidnight) return _VowlThemeChoice.midnight;
    if (state.isDark) return _VowlThemeChoice.dark;
    return _VowlThemeChoice.light;
  }

  Future<void> _selectChoice(BuildContext context, _VowlThemeChoice choice) async {
    _hapticSelect();
    final cubit = context.read<ThemeCubit>();
    switch (choice) {
      case _VowlThemeChoice.light:
        await cubit.toggleSystemTheme(false);
        await cubit.toggleMidnight(false);
        await cubit.toggleTheme(false);
      case _VowlThemeChoice.dark:
        await cubit.toggleSystemTheme(false);
        await cubit.toggleMidnight(false);
        await cubit.toggleTheme(true);
      case _VowlThemeChoice.midnight:
        await cubit.toggleSystemTheme(false);
        await cubit.toggleMidnight(true);
        await cubit.toggleTheme(true);
      case _VowlThemeChoice.system:
        await cubit.toggleMidnight(false);
        await cubit.toggleSystemTheme(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final themeState = context.select<ThemeCubit, ThemeState>((c) => c.state);
    final active = _activeChoice(themeState);

    final footerText = switch (active) {
      _VowlThemeChoice.system => context.tr(
        'settings.theme_footer_system',
        fallback: 'Automatically matches your device appearance.',
      ),
      _VowlThemeChoice.midnight => context.tr(
        'settings.theme_footer_midnight',
        fallback: 'High-contrast OLED pure black backdrop enabled.',
      ),
      _VowlThemeChoice.dark => context.tr(
        'settings.theme_footer_dark',
        fallback: 'Low-glare slate surface enabled.',
      ),
      _VowlThemeChoice.light => context.tr(
        'settings.theme_footer_light',
        fallback: 'Crisp Clean-White Swiss editorial paper.',
      ),
    };

    return VowlBentoCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _ThemeOptionTile(
                  label: context.tr('settings.theme_light', fallback: 'Light'),
                  icon: Icons.wb_sunny_outlined,
                  swatchColor: const Color(0xFFFAFAFC),
                  swatchBorder: AppColors.slate200,
                  isSelected: active == _VowlThemeChoice.light,
                  onTap: () => _selectChoice(context, _VowlThemeChoice.light),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ThemeOptionTile(
                  label: context.tr('settings.theme_dark', fallback: 'Dark'),
                  icon: Icons.dark_mode_outlined,
                  swatchColor: const Color(0xFF151B2E),
                  swatchBorder: const Color(0xFF2B3550),
                  isSelected: active == _VowlThemeChoice.dark,
                  onTap: () => _selectChoice(context, _VowlThemeChoice.dark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ThemeOptionTile(
                  label: context.tr(
                    'settings.theme_midnight',
                    fallback: 'Midnight',
                  ),
                  icon: Icons.brightness_2_outlined,
                  swatchColor: const Color(0xFF000000),
                  swatchBorder: const Color(0xFF262626),
                  isSelected: active == _VowlThemeChoice.midnight,
                  onTap: () => _selectChoice(context, _VowlThemeChoice.midnight),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ThemeOptionTile(
                  label: context.tr('settings.theme_system', fallback: 'System'),
                  icon: Icons.brightness_auto_outlined,
                  swatchColor: tokens.bentoCompartment,
                  swatchBorder: tokens.border,
                  isSelected: active == _VowlThemeChoice.system,
                  onTap: () => _selectChoice(context, _VowlThemeChoice.system),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            footerText,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color swatchColor;
  final Color swatchBorder;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionTile({
    required this.label,
    required this.icon,
    required this.swatchColor,
    required this.swatchBorder,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Semantics(
      selected: isSelected,
      button: true,
      label: label,
      child: Material(
        color: isSelected
            ? indigo.withValues(alpha: 0.08)
            : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? indigo : tokens.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: swatchColor,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: swatchBorder),
                  ),
                  child: Icon(
                    icon,
                    size: 13,
                    color: swatchColor.computeLuminance() > 0.5
                        ? AppColors.slate800
                        : Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    softWrap: true,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, size: 16, color: indigo),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento modal sheet for choosing app display language (`<= 220` lines).
class LanguagePickerSheet extends StatefulWidget {
  const LanguagePickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const LanguagePickerSheet(),
    );
  }

  @override
  State<LanguagePickerSheet> createState() => _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends State<LanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LocaleInfo> _filteredLocales() {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return LocaleService.supportedLocales;
    return LocaleService.supportedLocales.where((item) {
      return item.name.toLowerCase().contains(trimmed) ||
          item.nativeName.toLowerCase().contains(trimmed) ||
          item.locale.languageCode.toLowerCase().contains(trimmed);
    }).toList();
  }

  Future<void> _selectLocale(LocaleInfo info) async {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    } catch (_) {}
    final localeService = di.sl.isRegistered<LocaleService>() ? di.sl<LocaleService>() : LocaleService();
    await localeService.setLocale(info.locale);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final localeService = di.sl.isRegistered<LocaleService>() ? di.sl<LocaleService>() : LocaleService();
    final currentCode = localeService.currentLocale.languageCode;
    final locales = _filteredLocales();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: tokens.border),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, (safeBottom > 0 ? safeBottom : 16) + bottomInset + 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.border),
                ),
                child: Icon(Icons.language_outlined, size: 19, color: tokens.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr('settings.app_language', fallback: 'App Language'),
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
              ),
              Material(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Icon(Icons.close_rounded, size: 18, color: tokens.textSecondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: context.tr('settings.search_languages', fallback: 'Search languages...'),
              prefixIcon: Icon(Icons.search_rounded, size: 18, color: tokens.textTertiary),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close_rounded, size: 18, color: tokens.textTertiary),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: tokens.bentoCompartment,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: indigo, width: 1.5)),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: locales.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      context.tr('settings.no_languages_found', fallback: 'No matching languages found.'),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: locales.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final info = locales[index];
                      final isSelected = info.locale.languageCode == currentCode;
                      return Material(
                        color: isSelected ? indigo.withValues(alpha: 0.08) : tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () => _selectLocale(info),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isSelected ? indigo : tokens.border, width: isSelected ? 1.5 : 1),
                            ),
                            child: Row(
                              children: [
                                Text(info.flag, style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        info.nativeName,
                                        softWrap: true,
                                        style: textTheme.bodyMedium?.copyWith(
                                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                      if (info.nativeName != info.name)
                                        Text(
                                          info.name,
                                          softWrap: true,
                                          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                                        ),
                                    ],
                                  ),
                                ),
                                if (isSelected) Icon(Icons.check_circle_rounded, size: 18, color: indigo),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

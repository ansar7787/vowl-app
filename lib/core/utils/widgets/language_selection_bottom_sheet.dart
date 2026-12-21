import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_helper.dart';
import 'package:vowl/core/utils/widgets/language_selection_tile.dart';

/// Unified Clean-White Swiss Bento modal sheet for picking and managing
/// Vowl's 58 offline/online translation language packs.
class LanguageSelectionBottomSheet extends StatefulWidget {
  final bool isSource;
  final String? currentLanguage;
  final List<String>? downloadedLanguages;
  final ValueChanged<String>? onSelected;
  final String? title;
  final String? subtitle;

  const LanguageSelectionBottomSheet({
    super.key,
    this.isSource = false,
    this.currentLanguage,
    this.downloadedLanguages,
    this.onSelected,
    this.title,
    this.subtitle,
  });

  static Future<String?> show(
    BuildContext context, {
    bool isSource = false,
    String? currentLanguage,
    List<String>? downloadedLanguages,
    ValueChanged<String>? onSelected,
    String? title,
    String? subtitle,
  }) {
    TtsSpeakerButtonWidget.stopAll();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LanguageSelectionBottomSheet(
        isSource: isSource,
        currentLanguage: currentLanguage,
        downloadedLanguages: downloadedLanguages,
        onSelected: onSelected,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<LanguageSelectionBottomSheet> createState() =>
      _LanguageSelectionBottomSheetState();
}

class _LanguageSelectionBottomSheetState
    extends State<LanguageSelectionBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TranslationService _service =
      di.sl.isRegistered<TranslationService>()
      ? di.sl<TranslationService>()
      : TranslationService();

  late final List<String> _allLanguages;
  List<String> _filteredLanguages = [];
  String? _activeLanguage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _allLanguages = TranslationService.supportedLanguages.keys.toList()..sort();
    _filteredLanguages = List.from(_allLanguages);
    _activeLanguage = widget.currentLanguage;

    if (widget.downloadedLanguages != null &&
        widget.downloadedLanguages!.isNotEmpty) {
      _service.downloadedLanguagesNotifier.value =
          widget.downloadedLanguages!.toSet();
      _isLoading = false;
    } else if (_service.downloadedLanguagesNotifier.value.isNotEmpty) {
      _isLoading = false;
    }

    _searchController.addListener(_onSearchChanged);
    _service.downloadedLanguagesNotifier.addListener(_onUpdated);
    _service.downloadingProgressNotifier.addListener(_onUpdated);
    _loadInitialMetadata();
  }

  void _onUpdated() {
    if (mounted) setState(() {});
  }

  Future<void> _loadInitialMetadata() async {
    try {
      if (widget.currentLanguage == null) {
        final configured = widget.isSource
            ? await _service.getConfiguredSourceLanguageName()
            : await _service.getConfiguredLanguageName();
        if (mounted && configured != null) _activeLanguage = configured;
      }
      await _service.refreshDownloadedLanguages();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _service.downloadedLanguagesNotifier.removeListener(_onUpdated);
    _service.downloadingProgressNotifier.removeListener(_onUpdated);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final q = _searchController.text.toLowerCase().trim();
    setState(() {
      if (q.isEmpty) {
        _filteredLanguages = List.from(_allLanguages);
      } else {
        _filteredLanguages = _allLanguages.where((lang) {
          if (lang.toLowerCase().contains(q)) return true;
          final aliases = TranslationService.languageAliases[lang];
          return aliases != null && aliases.any((a) => a.toLowerCase().contains(q));
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final downloadedSet = _service.downloadedLanguagesNotifier.value;
    final downloadingMap = _service.downloadingProgressNotifier.value;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(999)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.title ??
                      (widget.isSource
                          ? context.tr('translation.select_source_title', fallback: 'Translate from')
                          : context.tr('translation.select_target_title', fallback: 'Translate to')),
                  softWrap: true,
                  style: textTheme.titleLarge?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.subtitle ??
                      context.tr('translation.select_lang_subtitle', fallback: '58 languages available offline once downloaded.'),
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
                  decoration: InputDecoration(
                    hintText: context.tr('translation.search_languages', fallback: 'Search languages...'),
                    hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: tokens.textTertiary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: _searchController.clear,
                            icon: Icon(Icons.close_rounded, size: 18, color: tokens.textTertiary),
                          )
                        : null,
                    filled: true,
                    fillColor: tokens.surfaceVariant,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: tokens.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: indigo, width: 1.5)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: 6,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, _) => ShimmerLoading.rounded(height: 54, borderRadius: 14),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: _filteredLanguages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final lang = _filteredLanguages[i];
                      return LanguageSelectionTile(
                        language: lang,
                        isSelected: lang == _activeLanguage,
                        isDownloaded: downloadedSet.contains(lang),
                        downloadProgress: downloadingMap[lang],
                        onTapRow: () => LanguageSelectionHelper.applyLanguageSelection(
                          context,
                          _service,
                          lang: lang,
                          isSource: widget.isSource,
                          onSelected: widget.onSelected,
                        ),
                        onTapDownload: () => LanguageSelectionHelper.downloadPack(context, _service, lang),
                        onTapDelete: () => LanguageSelectionHelper.confirmAndDeletePack(context, _service, lang),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

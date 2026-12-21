import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_gate.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_logic.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_parts.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_translate.dart';

/// Full-width interactive Clean Swiss Bento Power Word challenge:
/// - Unsolved 3-choice quiz: 1 compact segmented `[🔊 | 🌐 Translate]` / `[🔊 | 🌐 EN]`
///   pill, balanced definition weight, and status-dot cloze blank row (`● ... ____ ...`).
/// - Solved/reveal: unlocks Word + IPA, `Listen` + true `0.3×`, filled blank, and `Next Word ›`.
class PowerWordFullBody extends StatelessWidget {
  final DailyWord word;
  final DailyWordSet wordSet;
  final Set<String> solvedIds;
  final bool solved;
  final bool revealed;
  final bool hasNextWord;
  final bool isNextBlockedByAd;
  final int unlockedCap;
  final int doneCount;
  final int totalCount;
  final Set<String> wrongOptions;
  final PowerWordTranslationUiState translationState;
  final Color indigoInk;
  final Color emeraldInk;
  final Color amberInk;
  final VoidCallback onOpenDailyWords;
  final VoidCallback onSpeakClue;
  final VoidCallback onSpeakNormal;
  final VoidCallback onSpeakSlow;
  final VoidCallback onToggleTranslate;
  final ValueChanged<String> onChoiceTap;
  final VoidCallback onReveal;
  final VoidCallback onNextWord;

  const PowerWordFullBody({
    super.key,
    required this.word,
    required this.wordSet,
    this.solvedIds = const {},
    required this.solved,
    required this.revealed,
    required this.hasNextWord,
    required this.isNextBlockedByAd,
    required this.unlockedCap,
    required this.doneCount,
    required this.totalCount,
    required this.wrongOptions,
    this.translationState = const PowerWordTranslationUiState(),
    required this.indigoInk,
    required this.emeraldInk,
    required this.amberInk,
    required this.onOpenDailyWords,
    required this.onSpeakClue,
    required this.onSpeakNormal,
    required this.onSpeakSlow,
    required this.onToggleTranslate,
    required this.onChoiceTap,
    required this.onReveal,
    required this.onNextWord,
  });

  TextStyle? _accentWordStyle(TextStyle? baseStyle, Color accent) => baseStyle?.copyWith(
        fontWeight: FontWeight.w800,
        color: accent,
        decoration: TextDecoration.underline,
        decorationColor: accent,
        decorationThickness: 1.5,
      );

  InlineSpan _buildClozeSpan(
    BuildContext context,
    String rawCloze,
    TextStyle? baseStyle, {
    required String fillWord,
    String? translatedFullExample,
  }) {
    final parts = rawCloze.replaceAll(RegExp(r'_{2,}'), '____').split('____');
    final blankColor = solved
        ? emeraldInk
        : (wrongOptions.isNotEmpty ? (context.isDark ? AppColors.rose500 : AppColors.rose700) : indigoInk);
    if (parts.length < 2) {
      final full = translatedFullExample?.trim() ?? '';
      if (solved && full.isNotEmpty) return _highlightWordSpan(full, fillWord, baseStyle, blankColor);
      return TextSpan(text: rawCloze, style: baseStyle);
    }
    final highlightStyle = _accentWordStyle(baseStyle, blankColor);
    return TextSpan(
      style: baseStyle,
      children: [
        for (int i = 0; i < parts.length; i++) ...[
          TextSpan(text: parts[i]),
          if (i < parts.length - 1) TextSpan(text: solved ? fillWord : '_____', style: highlightStyle),
        ],
      ],
    );
  }

  InlineSpan _highlightWordSpan(String sentence, String target, TextStyle? baseStyle, Color accent) {
    final trimmed = target.trim();
    final idx = trimmed.isEmpty ? -1 : sentence.toLowerCase().indexOf(trimmed.toLowerCase());
    if (idx < 0) return TextSpan(text: sentence, style: baseStyle);
    return TextSpan(
      style: baseStyle,
      children: [
        if (idx > 0) TextSpan(text: sentence.substring(0, idx)),
        TextSpan(text: sentence.substring(idx, idx + trimmed.length), style: _accentWordStyle(baseStyle, accent)),
        if (idx + trimmed.length < sentence.length) TextSpan(text: sentence.substring(idx + trimmed.length)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final options = HomePowerWordLogic.buildQuizOptions(word, wordSet, solvedIds: solvedIds);
    final isQuizMode = options.length >= 3;
    final showWordText = solved || !isQuizMode;
    final cloze = HomePowerWordLogic.formatClozePrompt(word);
    final activeTranslation = (translationState.showingTranslated && translationState.data?.wordId == word.id)
        ? translationState.data
        : null;
    final shownDef = activeTranslation?.definition.isNotEmpty == true ? activeTranslation!.definition : word.definition;
    final shownCloze = activeTranslation?.example.isNotEmpty == true ? activeTranslation!.example : cloze;
    final fillWord = activeTranslation != null && activeTranslation.word.isNotEmpty
        ? activeTranslation.word
        : word.word;
    final translatedFull = activeTranslation?.fullExample;
    final pos = word.partOfSpeech.trim();
    final phonetic = word.phonetic.trim();
    final ratio = totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final subtitleMeta = [
      if (activeTranslation != null && activeTranslation.word.isNotEmpty) activeTranslation.word,
      if (phonetic.isNotEmpty) phonetic,
      if (pos.isNotEmpty) '($pos)',
    ].join(' · ');
    final clueText = shownDef.trim().isNotEmpty
        ? shownDef.trim()
        : context.tr('home.power_word_guess_hint', fallback: 'Pick the matching word below');
    final statusDotColor = solved
        ? emeraldInk
        : (wrongOptions.isNotEmpty ? tokens.error : indigoInk);

    final wordHeaderBlock = InkWell(
      onTap: onOpenDailyWords,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(word.word, softWrap: true, style: textTheme.titleLarge?.copyWith(fontSize: 20, height: 1.15, fontWeight: FontWeight.w900, color: tokens.textPrimary, letterSpacing: -0.3)),
          if (subtitleMeta.isNotEmpty) ...[
            const SizedBox(height: 1.5),
            Text(subtitleMeta, softWrap: true, style: textTheme.bodySmall?.copyWith(height: 1.25, color: tokens.textSecondary, fontWeight: FontWeight.w500)),
          ],
        ],
      ),
    );

    final unsolvedPosLabel = Text(
      pos.isNotEmpty ? pos.toUpperCase() : 'CLUE',
      softWrap: true,
      style: textTheme.labelSmall?.copyWith(fontSize: 10.5, fontWeight: FontWeight.w800, color: indigoInk, letterSpacing: 0.55),
    );

    final audioRow = PowerWordActionStrip(
      showWordAudio: showWordText,
      isTranslating: translationState.isTranslating,
      showingTranslated: activeTranslation != null,
      hasTranslation: activeTranslation != null,
      indigoInk: indigoInk,
      emeraldInk: emeraldInk,
      defaultInk: indigoInk,
      onSpeakClue: onSpeakClue,
      onSpeakNormal: onSpeakNormal,
      onSpeakSlow: onSpeakSlow,
      onToggleTranslate: onToggleTranslate,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final wideRow = constraints.maxWidth >= 290 && scale < 1.35;
        final clozeStyle = textTheme.bodySmall?.copyWith(color: tokens.textSecondary, height: 1.35, fontWeight: FontWeight.w500);
        final showMeaning = !showWordText || solved || revealed;
        final meaningText = showWordText ? shownDef : clueText;
        final statusText = context.tr('home.power_word_got_it', fallback: 'Saved to Word Bank');
        final nextCtaText = !hasNextWord
            ? context.tr('home.power_word_review_cta', fallback: 'Practice Deck ›')
            : (isNextBlockedByAd
                  ? context.tr(HomePowerWordLogic.gateCopy(unlockedCap).nextLockKey, fallback: HomePowerWordLogic.gateCopy(unlockedCap).nextLockFallback)
                  : context.tr('home.power_word_next', fallback: 'Next Word ›'));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            VowlProgressBar(progress: ratio, height: 4, activeColor: solved && !hasNextWord ? emeraldInk : indigoInk, trackColor: tokens.divider),
            const SizedBox(height: 7),
            if (showWordText) ...[
              wordHeaderBlock,
              const SizedBox(height: 7),
              audioRow,
            ] else if (wideRow)
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: unsolvedPosLabel), const SizedBox(width: 6), Flexible(flex: 0, child: audioRow)])
            else ...[
              unsolvedPosLabel,
              const SizedBox(height: 5),
              audioRow,
            ],
            if (showMeaning && meaningText.isNotEmpty) ...[
              SizedBox(height: showWordText ? 7 : 6),
              Text(
                meaningText,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: showWordText ? null : 13,
                  fontWeight: showWordText ? FontWeight.w500 : FontWeight.w600,
                  color: showWordText ? tokens.textSecondary : tokens.textPrimary,
                  height: 1.32,
                ),
              ),
            ],
            if (shownCloze.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 6, height: 6, margin: const EdgeInsets.only(top: 5), decoration: BoxDecoration(color: statusDotColor, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      _buildClozeSpan(
                        context,
                        shownCloze,
                        clozeStyle,
                        fillWord: fillWord,
                        translatedFullExample: solved ? translatedFull : null,
                      ),
                      softWrap: true,
                    ),
                  ),
                ],
              ),
            ],
            if (isQuizMode) ...[
              const SizedBox(height: 8),
              if (solved) ...[
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.check_circle_rounded, size: 14, color: emeraldInk),
                        const SizedBox(width: 5),
                        Text(statusText, softWrap: true, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: emeraldInk)),
                      ]),
                      InkWell(
                        onTap: hasNextWord ? onNextWord : onOpenDailyWords,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(nextCtaText, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: hasNextWord && isNextBlockedByAd ? amberInk : indigoInk)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!hasNextWord) ...[const SizedBox(height: 6), PowerWordRewardPills(indigoInk: indigoInk, emeraldInk: emeraldInk)],
              ] else
                PowerWordChoiceBar(options: options, wrongOptions: wrongOptions, wideRow: wideRow, isDark: isDark, onChoiceTap: onChoiceTap),
            ] else if (!revealed) ...[
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: PowerWordChoicePill(label: context.tr('home.power_word_reveal', fallback: 'Tap to show meaning'), isWrong: false, isDark: isDark, foregroundColor: indigoInk, onTap: onReveal),
              ),
            ],
          ],
        );
      },
    );
  }
}

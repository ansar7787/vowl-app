import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';

/// Clean Swiss Bento mistake review card with inline green answer highlight,
/// listen TTS button, and lazy inline translation support.
class MasteryDuelMistakeReviewTile extends StatefulWidget {
  final MasteryDuelAnswerReview review;
  final Color accentColor;

  const MasteryDuelMistakeReviewTile({
    super.key,
    required this.review,
    required this.accentColor,
  });

  @override
  State<MasteryDuelMistakeReviewTile> createState() =>
      _MasteryDuelMistakeReviewTileState();
}

class _MasteryDuelMistakeReviewTileState
    extends State<MasteryDuelMistakeReviewTile> {
  static final RegExp _gapPattern = RegExp(r'_{2,}|\[TARGET\]|\{\{gap\}\}');

  String? _translated;
  String? _translatedLocale;
  bool _showTranslation = false;

  String _resolvedPlainText(MasteryDuelQuestion q) {
    if (_gapPattern.hasMatch(q.prompt)) {
      return q.prompt.replaceAll(_gapPattern, q.correctOption);
    }
    return '${q.prompt} — ${q.correctOption}';
  }

  List<InlineSpan> _buildInlineAnswerSpans(
    MasteryDuelQuestion q,
    TextStyle answerStyle,
  ) {
    final matches = _gapPattern.allMatches(q.prompt).toList();
    if (matches.isEmpty) {
      return [
        TextSpan(text: q.prompt),
        const TextSpan(text: '  •  '),
        TextSpan(text: q.correctOption, style: answerStyle),
      ];
    }

    final spans = <InlineSpan>[];
    int cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: q.prompt.substring(cursor, match.start)));
      }
      spans.add(TextSpan(text: q.correctOption, style: answerStyle));
      cursor = match.end;
    }
    if (cursor < q.prompt.length) {
      spans.add(TextSpan(text: q.prompt.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final m = widget.review;
    final resolvedText = _resolvedPlainText(m.question);
    final sourceText = m.question.explanation.isNotEmpty
        ? '$resolvedText\n${m.question.explanation}'
        : resolvedText;
    final promptStyle = textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: tokens.textPrimary,
    );
    final answerStyle = promptStyle?.copyWith(
      fontWeight: FontWeight.w900,
      color: tokens.success,
    );
    const chipPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 5);
    final chipBg = widget.accentColor.withValues(alpha: 0.12);
    final chipBorder = widget.accentColor.withValues(alpha: 0.28);
    final chipStyle = textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w800,
      color: widget.accentColor,
    );

    final speakText = (_gapPattern.hasMatch(m.question.prompt)
            ? m.question.prompt.replaceAll(_gapPattern, m.question.correctOption)
            : (m.question.ttsText ?? m.question.correctOption))
        .trim();

    return VowlBentoCard(
      borderRadius: 14,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: promptStyle,
              children: _buildInlineAnswerSpans(
                m.question,
                answerStyle ?? const TextStyle(),
              ),
            ),
            softWrap: true,
          ),
          if (m.question.explanation.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              m.question.explanation,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (speakText.isNotEmpty)
                Material(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      unawaited(TtsSpeakerButtonWidget.stopAll());
                      if (di.sl.isRegistered<TtsService>()) {
                        unawaited(di.sl<TtsService>().speak(speakText));
                      }
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 30),
                      padding: chipPadding,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: chipBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 13,
                            color: widget.accentColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            context.tr(
                              'mastery_duel.listen',
                              fallback: 'Listen',
                            ),
                            style: chipStyle,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_translated == null)
                TranslateButtonWidget(
                  originalText: sourceText,
                  label: context.tr(
                    'mastery_duel.translate',
                    fallback: 'Translate',
                  ),
                  iconSize: 13,
                  iconColor: widget.accentColor,
                  backgroundColor: chipBg,
                  borderColor: chipBorder,
                  borderRadius: 8,
                  minHeight: 30,
                  padding: chipPadding,
                  labelStyle: chipStyle,
                  onTranslationComplete: (_) {},
                  onTranslationWithLanguage: (txt, langCode) {
                    if (!mounted) return;
                    setState(() {
                      _translated = txt;
                      _translatedLocale = langCode;
                      _showTranslation = true;
                    });
                  },
                )
              else
                Material(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        setState(() => _showTranslation = !_showTranslation),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 30),
                      padding: chipPadding,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: chipBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.languages,
                            size: 13,
                            color: widget.accentColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _showTranslation
                                ? context.tr(
                                    'mastery_duel.hide_translation',
                                    fallback: 'Hide translation',
                                  )
                                : context.tr(
                                    'mastery_duel.show_translation',
                                    fallback: 'Show translation',
                                  ),
                            style: chipStyle,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_showTranslation && _translated != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _translated!,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TtsSpeakerButtonWidget(
                    text: _translated!,
                    locale: _translatedLocale,
                    color: widget.accentColor,
                    size: 16,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

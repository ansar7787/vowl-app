import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/speech_service.dart';

/// Optional spoken-practice check chip using [SpeechService] after solving an exercise.
class PracticeSpeakCheckChip extends StatefulWidget {
  final String expectedPhrase;

  const PracticeSpeakCheckChip({super.key, required this.expectedPhrase});

  @override
  State<PracticeSpeakCheckChip> createState() => _PracticeSpeakCheckChipState();
}

class _PracticeSpeakCheckChipState extends State<PracticeSpeakCheckChip> {
  bool _isListening = false;
  String? _statusText;
  bool? _matched;

  @override
  void dispose() {
    if (_isListening && di.sl.isRegistered<SpeechService>()) {
      di.sl<SpeechService>().cancel();
    }
    super.dispose();
  }

  Future<void> _toggleListen() async {
    if (!di.sl.isRegistered<SpeechService>()) {
      setState(() {
        _matched = null;
        _statusText = 'Microphone unavailable on this device.';
      });
      return;
    }
    final speech = di.sl<SpeechService>();
    if (_isListening) {
      await speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    setState(() {
      _isListening = true;
      _matched = null;
      _statusText = 'Listening... say "${widget.expectedPhrase}"';
    });

    try {
      final ready = await speech.initializeStt();
      if (!ready) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _statusText = 'Microphone permission needed to practice speaking.';
          });
        }
        return;
      }

      await speech.listen(
        onResult: (candidates, isFinal) {
          if (!mounted || candidates.isEmpty) return;
          final spoken = candidates.first.trim();
          final matched = _matchesPhrase(spoken, widget.expectedPhrase);
          setState(() {
            _matched = matched;
            _statusText = matched
                ? 'Good pronunciation: "$spoken"'
                : 'Heard: "$spoken" — try emphasizing each word.';
            if (isFinal) _isListening = false;
          });
        },
        onDone: () {
          if (mounted) setState(() => _isListening = false);
        },
        pauseFor: const Duration(seconds: 3),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _statusText = 'Could not start speech check right now.';
        });
      }
    }
  }

  bool _matchesPhrase(String spoken, String expected) {
    final normSpoken = spoken.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), '');
    final tokens = expected
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z\s]'), '')
        .split(RegExp(r'\s+'))
        .where((t) => t.length > 1)
        .toList();
    if (tokens.isEmpty) return normSpoken.isNotEmpty;
    final hits = tokens.where((t) => normSpoken.contains(t)).length;
    return hits >= (tokens.length / 2).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 8.h),
        Align(
          alignment: Alignment.centerLeft,
          child: ScaleButton(
            debounceDuration: const Duration(milliseconds: 180),
            onTap: _toggleListen,
            child: Container(
              constraints: BoxConstraints(minHeight: 48.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: _isListening
                    ? AppColors.rose500.withValues(alpha: 0.14)
                    : (isDark ? AppColors.slate800 : Colors.white),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: _isListening
                      ? AppColors.rose500
                      : AppColors.emerald500.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isListening ? Icons.stop_rounded : Icons.mic_none_rounded,
                    size: 18.r,
                    color: _isListening
                        ? AppColors.rose500
                        : AppColors.emerald500,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    _isListening ? 'Stop' : 'Say it aloud',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_statusText != null) ...[
          SizedBox(height: 6.h),
          Text(
            _statusText!,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w500,
              color: _matched == true
                  ? AppColors.emerald500
                  : (_matched == false
                        ? AppColors.rose500
                        : (isDark ? AppColors.slate300 : AppColors.slate600)),
            ),
          ),
        ],
      ],
    );
  }
}

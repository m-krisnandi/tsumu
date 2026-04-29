import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/tts_service.dart';

class CardFaceWidget extends StatelessWidget {
  final bool isDark;
  final bool isFront;
  final String text;

  const CardFaceWidget({
    super.key,
    required this.isDark,
    required this.isFront,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isFront
              ? (isDark ? AppTheme.darkBorder : AppTheme.lightBorder)
              : AppTheme.primary.withValues(alpha: 0.5),
          width: isFront ? 1 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isFront ? Colors.black : AppTheme.primary)
                .withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isFront ? 60 : 22,
                          fontWeight: FontWeight.w700,
                          color:
                              isDark ? AppTheme.darkText : AppTheme.lightText,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (isFront) ...[
                      const SizedBox(height: 32),
                      Text(
                        'Tap to see answer',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IconButton(
              icon: const Icon(Icons.volume_up_rounded, size: 22),
              color: AppTheme.primary.withValues(alpha: 0.7),
              onPressed: () async {
                final tts = TtsService.instance;
                final ok = await tts.speak(text);
                if (!ok && context.mounted) {
                  final lang = tts.lastDetectedLanguage;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '$lang TTS not available. Install $lang in your TTS settings.',
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      backgroundColor: AppTheme.warning,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

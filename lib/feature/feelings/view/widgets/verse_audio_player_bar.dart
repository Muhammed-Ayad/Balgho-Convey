import 'package:flutter/material.dart';
import 'package:great_quran/core/helpers/extensions.dart';
import 'package:great_quran/core/theme/dimensions.dart';
import 'package:great_quran/feature/feelings/logic/models/feeling_verse_model.dart';
import 'package:great_quran/feature/feelings/logic/providers/feelings_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class VerseAudioPlayerBar extends ConsumerWidget {
  final FeelingVerseModel verse;
  final int index;

  const VerseAudioPlayerBar({
    super.key,
    required this.verse,
    required this.index,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(feelingAudioNotifierProvider);
    final primary = context.colorScheme.primary;

    final isCurrentVerse = audioState.activeAyahIndex == index;
    final status =
        isCurrentVerse ? audioState.status : VerseAudioStatus.initial;

    final isPlaying = status == VerseAudioStatus.playing;
    final isLoading = status == VerseAudioStatus.loading;
    final isError = status == VerseAudioStatus.error;

    return Container(
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(D.sizeLarge),
        border: Border.all(
          color: primary.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(D.sizeLarge),
          onTap: () async {
            final notifier = ref.read(feelingAudioNotifierProvider.notifier);
            if (isPlaying) {
              await notifier.pauseVerse();
            } else if (isLoading) {
              await notifier.stopVerse();
            } else {
              await notifier.playVerse(
                index,
                verse.audioUrl,
                surahNumber: verse.surahNumber,
                ayahNumber: verse.ayahNumber,
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: D.sizeMedium,
              vertical: D.sizeSmall,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color:
                        isPlaying ? primary : primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isPlaying ? Colors.white : primary,
                            ),
                          ),
                        )
                      : Icon(
                          isError
                              ? Icons.refresh_rounded
                              : isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                          color: isPlaying ? Colors.white : primary,
                          size: 22,
                        ),
                ),
                const SizedBox(width: D.sizeSmall),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isError
                          ? "إعادة المحاولة"
                          : isPlaying
                              ? "تلاوة جارية..."
                              : isLoading
                                  ? "جاري التحميل..."
                                  : "استمع للتلاوة",
                      style: TextStyle(
                        color: isError ? context.colorScheme.error : primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      "بصوت الشيخ محمود خليل الحصري",
                      style: TextStyle(
                        color: context.colorScheme.onSurface
                            .withValues(alpha: 0.65),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

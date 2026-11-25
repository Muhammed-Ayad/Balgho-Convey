import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:great_quran/core/services/azan_audio_cache_service.dart';
import 'package:great_quran/core/services/notification_scheduler_service.dart';
import 'package:great_quran/feature/azan/logic/providers/azan_provider.dart';
import 'package:great_quran/feature/notifications/logic/providers/notification_settings_provider.dart';
import 'package:great_quran/feature/notifications/logic/repo/notification_settings_repository.dart';
import 'package:great_quran/feature/settings/logic/models/azan_sound_option.dart';
import 'package:great_quran/feature/settings/logic/repo/azan_settings_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

enum AzanAudioPreviewStatus { initial, loading, playing, error }

class AzanAudioPreviewState {
  final AzanVoice? voice;
  final AzanAudioPreviewStatus status;
  final String? errorMessage;

  const AzanAudioPreviewState({
    this.voice,
    this.status = AzanAudioPreviewStatus.initial,
    this.errorMessage,
  });

  bool get isLoading => status == AzanAudioPreviewStatus.loading;
  bool get isPlaying => status == AzanAudioPreviewStatus.playing;

  AzanAudioPreviewState copyWith({
    AzanVoice? voice,
    AzanAudioPreviewStatus? status,
    String? errorMessage,
    bool clearVoice = false,
  }) {
    return AzanAudioPreviewState(
      voice: clearVoice ? null : (voice ?? this.voice),
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AzanAudioPreviewState &&
          runtimeType == other.runtimeType &&
          voice == other.voice &&
          status == other.status &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => voice.hashCode ^ status.hashCode ^ errorMessage.hashCode;
}

class AzanAudioPreviewNotifier extends StateNotifier<AzanAudioPreviewState> {
  final AzanAudioCacheService _cacheService;
  final AudioPlayer _audioPlayer;
  int _currentSession = 0;
  StreamSubscription<void>? _completeSubscription;
  StreamSubscription<PlayerState>? _stateSubscription;

  AzanAudioPreviewNotifier(this._cacheService, {AudioPlayer? player})
      : _audioPlayer = player ?? AudioPlayer(),
        super(const AzanAudioPreviewState()) {
    _initSubscriptions();
  }

  void _initSubscriptions() {
    _completeSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        state = const AzanAudioPreviewState();
      }
    });

    _stateSubscription =
        _audioPlayer.onPlayerStateChanged.listen((playerState) {
      if (!mounted) return;
      if (playerState == PlayerState.playing &&
          state.status != AzanAudioPreviewStatus.playing) {
        state = state.copyWith(status: AzanAudioPreviewStatus.playing);
      } else if ((playerState == PlayerState.stopped ||
              playerState == PlayerState.completed) &&
          state.status != AzanAudioPreviewStatus.initial) {
        state = const AzanAudioPreviewState();
      }
    });
  }

  Future<void> togglePreview(AzanVoice voice) async {
    if (voice == AzanVoice.silent || voice.sampleUrl.isEmpty) {
      return;
    }

    if (state.voice == voice) {
      if (state.isLoading || state.isPlaying) {
        await stop();
        return;
      }
    }

    final session = ++_currentSession;
    state = AzanAudioPreviewState(
      voice: voice,
      status: AzanAudioPreviewStatus.loading,
    );

    try {
      await _audioPlayer.stop();
      if (session != _currentSession) return;

      final cachedPath = await _cacheService.getCachedFilePath(voice);
      if (session != _currentSession) return;

      if (cachedPath != null && await File(cachedPath).exists()) {
        if (session != _currentSession) return;
        await _audioPlayer.play(
          DeviceFileSource(cachedPath),
          mode: PlayerMode.mediaPlayer,
        );
      } else {
        String? targetPath;
        try {
          targetPath = await _cacheService.ensureCached(voice);
        } catch (_) {
          targetPath = null;
        }

        if (session != _currentSession) return;

        if (targetPath != null && await File(targetPath).exists()) {
          await _audioPlayer.play(
            DeviceFileSource(targetPath),
            mode: PlayerMode.mediaPlayer,
          );
        } else {
          await _audioPlayer.play(
            UrlSource(voice.sampleUrl),
            mode: PlayerMode.mediaPlayer,
          );
        }
      }

      if (session != _currentSession) {
        await _audioPlayer.stop();
        return;
      }

      state = state.copyWith(status: AzanAudioPreviewStatus.playing);
    } catch (_) {
      if (session == _currentSession && mounted) {
        state = const AzanAudioPreviewState();
        Fluttertoast.showToast(
          msg: "تعذر تشغيل صوت الأذان، يرجى التحقق من اتصال الإنترنت",
        );
      }
    }
  }

  Future<void> stop() async {
    _currentSession++;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) {
      state = const AzanAudioPreviewState();
    }
  }

  @override
  void dispose() {
    _currentSession++;
    _completeSubscription?.cancel();
    _stateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}

final azanAudioPreviewProvider = StateNotifierProvider.autoDispose<
    AzanAudioPreviewNotifier, AzanAudioPreviewState>((ref) {
  final cacheService = ref.read(AzanAudioCacheService.provider);
  return AzanAudioPreviewNotifier(cacheService);
});

class AzanSettingsNotifier
    extends StateNotifier<AsyncValue<AzanNotificationPreferences>> {
  static final provider = StateNotifierProvider<AzanSettingsNotifier,
      AsyncValue<AzanNotificationPreferences>>((ref) {
    return AzanSettingsNotifier(
      ref.read(AzanSettingsRepository.provider),
      ref,
    );
  });

  final IAzanSettingsRepository _repository;
  final Ref _ref;

  AzanSettingsNotifier(this._repository, this._ref)
      : super(const AsyncValue.loading()) {
    loadPreferences();
  }

  AzanVoice? get currentlyPlayingVoice {
    final preview = _ref.read(azanAudioPreviewProvider);
    return preview.isPlaying ? preview.voice : null;
  }

  Future<void> loadPreferences() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getPreferences());
  }

  Future<void> updatePreferences(AzanNotificationPreferences prefs) async {
    await _repository.savePreferences(prefs);
    state = AsyncValue.data(prefs);
  }

  Future<void> setDaylightSavingMode(DaylightSavingMode mode) async {
    final current = state.value ?? const AzanNotificationPreferences();
    final updated = current.copyWith(daylightSavingMode: mode);
    await updatePreferences(updated);
    try {
      await _ref.read(AzanTimeNotifier.provider.notifier).getAzan();
      final settings = await _ref
          .read(NotificationSettingsRepository.provider)
          .getSettings();
      await _ref
          .read(NotificationSchedulerService.provider)
          .syncSchedules(settings);
    } catch (_) {}
  }

  Future<void> setMinuteAdjustment(int minutes) async {
    final current = state.value ?? const AzanNotificationPreferences();
    final updated = current.copyWith(minuteAdjustment: minutes);
    await updatePreferences(updated);
    try {
      await _ref.read(AzanTimeNotifier.provider.notifier).getAzan();
      final settings = await _ref
          .read(NotificationSettingsRepository.provider)
          .getSettings();
      await _ref
          .read(NotificationSchedulerService.provider)
          .syncSchedules(settings);
    } catch (_) {}
  }

  Future<void> setVoice(AzanVoice voice) async {
    final current = state.value ?? const AzanNotificationPreferences();
    final updated = current.copyWith(selectedVoice: voice);
    await updatePreferences(updated);
    try {
      final settings = await _ref
          .read(NotificationSettingsRepository.provider)
          .getSettings();
      await _ref
          .read(NotificationSchedulerService.provider)
          .syncSchedules(settings);
    } catch (_) {}
  }

  Future<void> toggleFlipToMute(bool isEnabled) async {
    final current = state.value ?? const AzanNotificationPreferences();
    final updated = current.copyWith(flipToMute: isEnabled);
    await updatePreferences(updated);
  }

  Future<void> toggleEnabled(bool isEnabled) async {
    final current = state.value ?? const AzanNotificationPreferences();
    final updated = current.copyWith(isEnabled: isEnabled);
    await updatePreferences(updated);
    try {
      await _ref
          .read(NotificationSettingsNotifier.provider.notifier)
          .togglePrayerCategory(isEnabled);
    } catch (_) {}
  }

  Future<void> togglePrayer(String prayer, bool isEnabled) async {
    final current = state.value ?? const AzanNotificationPreferences();
    AzanNotificationPreferences updated;
    switch (prayer) {
      case 'fajr':
        updated = current.copyWith(fajr: isEnabled);
        break;
      case 'dhuhr':
        updated = current.copyWith(dhuhr: isEnabled);
        break;
      case 'asr':
        updated = current.copyWith(asr: isEnabled);
        break;
      case 'maghrib':
        updated = current.copyWith(maghrib: isEnabled);
        break;
      case 'isha':
        updated = current.copyWith(isha: isEnabled);
        break;
      default:
        updated = current;
    }
    await updatePreferences(updated);
    try {
      await _ref
          .read(NotificationSettingsNotifier.provider.notifier)
          .toggleSpecificPrayer(prayer, isEnabled);
    } catch (_) {}
  }

  Future<void> stopAudioPreview() async {
    await _ref.read(azanAudioPreviewProvider.notifier).stop();
  }

  Future<void> toggleVoicePreview(AzanVoice voice) async {
    await _ref.read(azanAudioPreviewProvider.notifier).togglePreview(voice);
  }
}

import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:great_quran/feature/feelings/logic/models/feeling_item_model.dart';
import 'package:great_quran/feature/feelings/logic/repo/feelings_repository.dart';
import 'package:great_quran/feature/radios/logic/providers/audio_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider/path_provider.dart';

final feelingsListProvider =
    FutureProvider<List<FeelingItemModel>>((ref) async {
  final repo = ref.watch(FeelingsRepository.provider);
  return repo.getFeelings();
});

enum VerseAudioStatus { initial, loading, playing, paused, error }

class VerseAudioState {
  final VerseAudioStatus status;
  final int activeAyahIndex;
  final String? errorMessage;

  const VerseAudioState({
    this.status = VerseAudioStatus.initial,
    this.activeAyahIndex = 0,
    this.errorMessage,
  });

  VerseAudioState copyWith({
    VerseAudioStatus? status,
    int? activeAyahIndex,
    String? errorMessage,
  }) {
    return VerseAudioState(
      status: status ?? this.status,
      activeAyahIndex: activeAyahIndex ?? this.activeAyahIndex,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerseAudioState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          activeAyahIndex == other.activeAyahIndex &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode =>
      status.hashCode ^ activeAyahIndex.hashCode ^ errorMessage.hashCode;
}

class FeelingAudioNotifier extends StateNotifier<VerseAudioState> {
  final Ref _ref;
  final AudioPlayer _player;
  final Dio _dio;
  int _currentPlaySession = 0;
  StreamSubscription<void>? _completeSubscription;
  StreamSubscription<PlayerState>? _stateSubscription;

  FeelingAudioNotifier(this._ref, {AudioPlayer? player, Dio? dio})
      : _player = player ?? AudioPlayer(),
        _dio = dio ?? Dio(),
        super(const VerseAudioState()) {
    _initSubscriptions();
  }

  void _initSubscriptions() {
    _completeSubscription = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        state = state.copyWith(status: VerseAudioStatus.initial);
      }
    });

    _stateSubscription = _player.onPlayerStateChanged.listen((playerState) {
      if (!mounted) return;
      if (playerState == PlayerState.playing &&
          state.status != VerseAudioStatus.playing) {
        state = state.copyWith(status: VerseAudioStatus.playing);
      } else if (playerState == PlayerState.paused &&
          state.status != VerseAudioStatus.paused) {
        state = state.copyWith(status: VerseAudioStatus.paused);
      } else if ((playerState == PlayerState.stopped ||
              playerState == PlayerState.completed) &&
          state.status != VerseAudioStatus.initial &&
          state.status != VerseAudioStatus.loading) {
        state = state.copyWith(status: VerseAudioStatus.initial);
      }
    });
  }

  Future<String?> _getVerseAudioDirectory() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final dir = Directory('${docsDir.path}/verse_sounds');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> playVerse(
    int index,
    String url, {
    int? surahNumber,
    int? ayahNumber,
  }) async {
    final session = ++_currentPlaySession;
    state = state.copyWith(
      status: VerseAudioStatus.loading,
      activeAyahIndex: index,
      errorMessage: null,
    );

    try {
      final radioNotifier = _ref.read(AudioNotifier.provider);
      if (radioNotifier.isPlaying) {
        await _ref.read(AudioNotifier.provider.notifier).togglePlayPause();
      }
    } catch (_) {}

    try {
      await _player.stop();
      if (session != _currentPlaySession) return;

      final dirPath = await _getVerseAudioDirectory();
      if (session != _currentPlaySession) return;

      String? filePath;
      if (dirPath != null && surahNumber != null && ayahNumber != null) {
        final targetFile =
            File('$dirPath/verse_${surahNumber}_$ayahNumber.mp3');
        if (await targetFile.exists() && await targetFile.length() > 500) {
          filePath = targetFile.path;
        } else {
          final tempPath = '${targetFile.path}.tmp';
          await _dio.download(
            url,
            tempPath,
            options: Options(
              connectTimeout: const Duration(seconds: 7),
              receiveTimeout: const Duration(seconds: 12),
            ),
          );
          final tempFile = File(tempPath);
          if (await tempFile.exists() && await tempFile.length() > 500) {
            await tempFile.rename(targetFile.path);
            filePath = targetFile.path;
          } else {
            throw Exception('Corrupted audio download');
          }
        }
      }

      if (session != _currentPlaySession) return;

      if (filePath != null) {
        await _player.play(DeviceFileSource(filePath));
      } else {
        await _dio.head(
          url,
          options: Options(
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
          ),
        );
        if (session != _currentPlaySession) return;
        await _player.play(UrlSource(url));
      }

      if (session != _currentPlaySession) {
        await _player.stop();
        return;
      }

      state = state.copyWith(status: VerseAudioStatus.playing);
    } catch (e) {
      if (session == _currentPlaySession && mounted) {
        state = state.copyWith(
          status: VerseAudioStatus.error,
          errorMessage: 'تعذر تشغيل التلاوة، يرجى التحقق من اتصال الإنترنت',
        );
        Fluttertoast.cancel();
        Fluttertoast.showToast(
          msg: 'تعذر تشغيل التلاوة، يرجى التحقق من اتصال الإنترنت',
          backgroundColor: Colors.red.shade700,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.BOTTOM,
        );
      }
    }
  }

  Future<void> pauseVerse() async {
    try {
      await _player.pause();
      if (mounted) {
        state = state.copyWith(status: VerseAudioStatus.paused);
      }
    } catch (_) {}
  }

  Future<void> stopVerse() async {
    _currentPlaySession++;
    try {
      await _player.stop();
      if (mounted) {
        state = state.copyWith(status: VerseAudioStatus.initial);
      }
    } catch (_) {}
  }

  void onPageChanged(int newIndex) {
    _currentPlaySession++;
    _player.stop();
    state = VerseAudioState(
      activeAyahIndex: newIndex,
      status: VerseAudioStatus.initial,
    );
  }

  @override
  void dispose() {
    _currentPlaySession++;
    _completeSubscription?.cancel();
    _stateSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }
}

final feelingAudioNotifierProvider =
    StateNotifierProvider.autoDispose<FeelingAudioNotifier, VerseAudioState>(
        (ref) {
  return FeelingAudioNotifier(ref);
});

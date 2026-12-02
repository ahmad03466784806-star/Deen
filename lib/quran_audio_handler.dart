import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Shared Quran playback engine for continuous, background recitation.
late QuranAudioHandler quranAudioHandler;

Future<void> initializeQuranAudio() async {
  quranAudioHandler = await AudioService.init<QuranAudioHandler>(
    builder: QuranAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.deen.quran',
      androidNotificationChannelName: 'Quran recitation',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
    ),
  );
}

class QuranAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<int?>? _indexSubscription;
  List<MediaItem> _items = [];

  QuranAudioHandler() {
    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace stackTrace) {
        playbackState.add(playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
        ));
      },
    );
    _indexSubscription = _player.currentIndexStream.listen((index) {
      if (index != null && index >= 0 && index < _items.length) {
        mediaItem.add(_items[index]);
      }
    });
  }

  /// Starts at the selected ayah and queues every remaining ayah in this
  /// Surah. just_audio advances automatically when each track completes.
  Future<void> playSurahFromAyah({
    required List<MediaItem> items,
    required List<Uri> uris,
    required int startIndex,
  }) async {
    if (items.isEmpty || items.length != uris.length) return;
    if (startIndex < 0 || startIndex >= items.length) return;

    _items = List<MediaItem>.unmodifiable(items);
    queue.add(_items);
    mediaItem.add(_items[startIndex]);

    await _player.setAudioSources(
      uris.map((uri) => AudioSource.uri(uri)).toList(),
      initialIndex: startIndex,
    );
    await play();
  }

  void _broadcastState(PlaybackEvent event) {
    final processingState = switch (_player.processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      androidCompactActionIndices: const [0, 1, 2],
      systemActions: const {MediaAction.seek},
      processingState: processingState,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
    ));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    final index = _player.currentIndex;
    if (index != null && index < _items.length - 1) {
      await _player.seekToNext();
      await _player.play();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final index = _player.currentIndex;
    if (index != null && index > 0) {
      await _player.seekToPrevious();
      await _player.play();
    } else {
      await _player.seek(Duration.zero);
      await _player.play();
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    // Keep the media session available while recitation is active.
  }

  @override
  Future<void> onNotificationDeleted() => stop();

  @override
  Future<void> onClose() async {
    await _indexSubscription?.cancel();
    await _player.dispose();
    await super.onClose();
  }
}

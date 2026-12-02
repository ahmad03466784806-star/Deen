import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Shared Quran playback engine. The service owns the player so recitation
/// can continue after the reader closes or the app is backgrounded.
late QuranAudioHandler quranAudioHandler;

Future<void> initializeQuranAudio() async {
  quranAudioHandler = await AudioService.init<QuranAudioHandler>(
    builder: QuranAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.deen.quran',
      androidNotificationChannelName: 'Quran recitation',
      // Keep the media service alive while paused so background resume is safe.
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
    ),
  );
}

class QuranAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer _player = AudioPlayer();

  QuranAudioHandler() {
    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace stackTrace) {
        playbackState.add(playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
        ));
      },
    );
  }

  Future<void> playAyah({
    required int globalNumber,
    required String surahName,
    required int ayahNumber,
    required Uri uri,
  }) async {
    final item = MediaItem(
      id: globalNumber.toString(),
      title: '$surahName • Ayah $ayahNumber',
      album: 'Al-Quran Majeed',
      artist: 'Mishary Rashid Alafasy',
    );
    mediaItem.add(item);
    queue.add([item]);
    await _player.setAudioSource(AudioSource.uri(uri));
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
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
      ],
      androidCompactActionIndices: const [0, 1],
      systemActions: const {MediaAction.seek},
      processingState: processingState,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
    ));
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    // Leave the foreground media session running during recitation.
  }
}

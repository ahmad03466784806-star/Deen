import 'offline_quran_audio_stub.dart'
    if (dart.library.io) 'offline_quran_audio_io.dart' as platform;

/// Platform-neutral facade for optional per-ayah offline audio downloads.
class OfflineQuranAudioService {
  OfflineQuranAudioService._();
  static final OfflineQuranAudioService instance = OfflineQuranAudioService._();

  Future<String?> localAyah(int globalAyahNumber) =>
      platform.localAyah(globalAyahNumber);

  Future<String> downloadAyah(int globalAyahNumber) =>
      platform.downloadAyah(globalAyahNumber);
}

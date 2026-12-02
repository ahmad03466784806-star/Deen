import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Downloads individual Alafasy ayah recordings for offline playback.
/// Audio is opt-in per ayah so the app does not consume large storage by default.
class OfflineQuranAudioService {
  OfflineQuranAudioService._();
  static final OfflineQuranAudioService instance = OfflineQuranAudioService._();

  Future<File?> localAyah(int globalAyahNumber) async {
    if (kIsWeb) return null;
    final directory = await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/deen_quran_audio/ayah_$globalAyahNumber.mp3',
    );
    return await file.exists() ? file : null;
  }

  Future<File> downloadAyah(int globalAyahNumber) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Offline audio downloads are available in the Android app.',
      );
    }
    final existing = await localAyah(globalAyahNumber);
    if (existing != null) return existing;

    final directory = await getApplicationDocumentsDirectory();
    final audioDirectory = Directory('${directory.path}/deen_quran_audio');
    await audioDirectory.create(recursive: true);
    final response = await http
        .get(Uri.https(
          'cdn.islamic.network',
          '/quran/audio/128/ar.alafasy/$globalAyahNumber.mp3',
        ))
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      throw Exception('Audio download failed (HTTP ${response.statusCode}).');
    }
    final file = File(
      '${audioDirectory.path}/ayah_$globalAyahNumber.mp3',
    );
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file;
  }
}

import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

Future<String?> localAyah(int globalAyahNumber) async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(
    '${directory.path}/deen_quran_audio/ayah_$globalAyahNumber.mp3',
  );
  return await file.exists() ? file.path : null;
}

Future<String> downloadAyah(int globalAyahNumber) async {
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
  final file = File('${audioDirectory.path}/ayah_$globalAyahNumber.mp3');
  await file.writeAsBytes(response.bodyBytes, flush: true);
  return file.path;
}

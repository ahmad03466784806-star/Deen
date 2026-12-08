import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Stores Quran text and the selected translations on the device.
/// The same cache works on Android and Flutter web via SharedPreferences.
class OfflineQuranService {
  OfflineQuranService._();
  static final OfflineQuranService instance = OfflineQuranService._();

  static const _surahListKey = 'offline_quran_surah_list_v1';
  static const _surahPrefix = 'offline_quran_surah_v1_';

  Future<List<dynamic>> loadSurahList() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_surahListKey);
    if (existing != null) return jsonDecode(existing) as List<dynamic>;
    try {
      final response = await http
          .get(Uri.https('api.alquran.cloud', '/v1/surah'))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('Quran source returned HTTP ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['code'] != 200) {
        throw Exception('Unable to load Surah list.');
      }
      final data = decoded['data'] as List<dynamic>;
      await prefs.setString(_surahListKey, jsonEncode(data));
      return data;
    } catch (_) {
      final cached = prefs.getString(_surahListKey);
      if (cached != null) return jsonDecode(cached) as List<dynamic>;
      rethrow;
    }
  }

  Future<List<dynamic>> loadSurah(int number) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_surahPrefix$number';
    final existing = prefs.getString(key);
    if (existing != null) return jsonDecode(existing) as List<dynamic>;
    try {
      final path =
          '/v1/surah/$number/editions/quran-uthmani,ur.jalandhry,en.sahih';
      final response = await http
          .get(Uri.https('api.alquran.cloud', path))
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200) {
        throw Exception('Quran source returned HTTP ${response.statusCode}.');
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['code'] != 200) {
        throw Exception('Quran source returned an error.');
      }
      final verses = _combineEditions(decoded['data'] as List<dynamic>);
      await prefs.setString(key, jsonEncode(verses));
      return verses;
    } catch (_) {
      final cached = prefs.getString(key);
      if (cached != null) return jsonDecode(cached) as List<dynamic>;
      rethrow;
    }
  }

  Future<void> downloadCompleteQuran({
    required void Function(int completed, int total) onProgress,
  }) async {
    if (await isComplete()) {
      onProgress(114, 114);
      return;
    }
    final surahs = await loadSurahList();
    const total = 114;
    for (var number = 1; number <= total; number++) {
      await loadSurah(number);
      onProgress(number, total);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('offline_quran_complete_v1', true);
    await prefs.setString(
      'offline_quran_downloaded_at_v1',
      DateTime.now().toIso8601String(),
    );
    // Keep the canonical list available even if a later refresh is offline.
    await prefs.setString(_surahListKey, jsonEncode(surahs));
  }

  Future<int> downloadedSurahCount() async {
    final prefs = await SharedPreferences.getInstance();
    var count = 0;
    for (var number = 1; number <= 114; number++) {
      if (prefs.getString('$_surahPrefix$number') != null) count++;
    }
    return count;
  }

  /// Removes locally cached Surah text while keeping the small Surah index.
  Future<void> clearOfflineQuran() async {
    final prefs = await SharedPreferences.getInstance();
    for (var number = 1; number <= 114; number++) {
      await prefs.remove('$_surahPrefix$number');
    }
    await prefs.remove('offline_quran_complete_v1');
    await prefs.remove('offline_quran_downloaded_at_v1');
  }

  Future<bool> isComplete() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('offline_quran_complete_v1') != true) return false;
    for (var number = 1; number <= 114; number++) {
      if (prefs.getString('$_surahPrefix$number') == null) return false;
    }
    return true;
  }

  List<dynamic> _combineEditions(List<dynamic> editions) {
    if (editions.length < 3) {
      throw Exception('Required Quran editions were not returned.');
    }
    final arabic = editions[0]['ayahs'] as List<dynamic>;
    final urdu = editions[1]['ayahs'] as List<dynamic>;
    final english = editions[2]['ayahs'] as List<dynamic>;
    if (arabic.length != urdu.length || arabic.length != english.length) {
      throw Exception('Arabic and translation verse counts do not match.');
    }
    return List.generate(
      arabic.length,
      (i) => {
        'number': arabic[i]['numberInSurah'],
        'globalNumber': arabic[i]['number'],
        'arabic': arabic[i]['text'],
        'urdu': urdu[i]['text'],
        'english': english[i]['text'],
      },
    );
  }
}

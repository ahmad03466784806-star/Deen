import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'hive_bootstrap.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the complete Quran text and selected translations in Hive.
///
/// Hive uses native local storage on Android and IndexedDB on the web, avoiding
/// the small per-origin localStorage quota that can be hit by SharedPreferences
/// when all 114 Surahs and three text editions are downloaded.
class OfflineQuranService {
  OfflineQuranService._();
  static final OfflineQuranService instance = OfflineQuranService._();

  static const _boxName = 'deen_offline_quran_v1';
  static const _surahListKey = 'surah_list';
  static const _surahPrefix = 'surah_';
  static const _legacySurahListKey = 'offline_quran_surah_list_v1';
  static const _legacySurahPrefix = 'offline_quran_surah_v1_';

  Future<Box<String>> _openBox() async {
    await HiveBootstrap.initialize();
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<String>(_boxName);
    }
    return Hive.openBox<String>(_boxName);
  }

  /// One-time, non-destructive migration from the earlier SharedPreferences
  /// cache. Old entries are removed only after the Hive copy is flushed.
  Future<Box<String>> _boxWithLegacyMigration() async {
    final box = await _openBox();
    if (box.get('legacy_migration_complete') == 'true') return box;
    final prefs = await SharedPreferences.getInstance();
    var migrated = false;

    final legacyList = prefs.getString(_legacySurahListKey);
    if (!box.containsKey(_surahListKey) && legacyList != null) {
      await box.put(_surahListKey, legacyList);
      migrated = true;
    }

    for (var number = 1; number <= 114; number++) {
      final legacyKey = '$_legacySurahPrefix$number';
      final value = prefs.getString(legacyKey);
      final key = '$_surahPrefix$number';
      if (!box.containsKey(key) && value != null) {
        await box.put(key, value);
        migrated = true;
      }
    }

    if (migrated) {
      await box.flush();
      await prefs.remove(_legacySurahListKey);
      for (var number = 1; number <= 114; number++) {
        await prefs.remove('$_legacySurahPrefix$number');
      }
    }
    await box.put('legacy_migration_complete', 'true');
    await box.flush();
    return box;
  }

  Future<List<dynamic>> loadSurahList() async {
    final box = await _boxWithLegacyMigration();
    final existing = box.get(_surahListKey);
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
      await box.put(_surahListKey, jsonEncode(data));
      return data;
    } catch (_) {
      final cached = box.get(_surahListKey);
      if (cached != null) return jsonDecode(cached) as List<dynamic>;
      rethrow;
    }
  }

  Future<List<dynamic>> loadSurah(int number) async {
    if (number < 1 || number > 114) {
      throw RangeError.range(number, 1, 114, 'number');
    }
    final box = await _boxWithLegacyMigration();
    final key = '$_surahPrefix$number';
    final existing = box.get(key);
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
      await box.put(key, jsonEncode(verses));
      return verses;
    } catch (_) {
      final cached = box.get(key);
      if (cached != null) return jsonDecode(cached) as List<dynamic>;
      rethrow;
    }
  }

  Future<void> downloadCompleteQuran({
    required void Function(int completed, int total) onProgress,
  }) async {
    final box = await _boxWithLegacyMigration();
    final surahs = await loadSurahList();
    const total = 114;
    var completed = 0;
    for (var number = 1; number <= total; number++) {
      await loadSurah(number);
      completed++;
      onProgress(completed, total);
    }
    await box.put('downloaded_at', DateTime.now().toIso8601String());
    await box.put('complete', 'true');
    await box.flush();
    await box.put(_surahListKey, jsonEncode(surahs));
  }

  Future<int> downloadedSurahCount() async {
    final box = await _boxWithLegacyMigration();
    var count = 0;
    for (var number = 1; number <= 114; number++) {
      if (box.containsKey('$_surahPrefix$number')) count++;
    }
    return count;
  }

  /// Removes downloaded Surah text while keeping the small Surah index.
  Future<void> clearOfflineQuran() async {
    final box = await _boxWithLegacyMigration();
    for (var number = 1; number <= 114; number++) {
      await box.delete('$_surahPrefix$number');
    }
    await box.delete('complete');
    await box.delete('downloaded_at');
    await box.flush();
  }

  Future<bool> isComplete() async {
    final box = await _boxWithLegacyMigration();
    if (box.get('complete') != 'true') return false;
    for (var number = 1; number <= 114; number++) {
      if (!box.containsKey('$_surahPrefix$number')) return false;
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

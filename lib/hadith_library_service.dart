import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import 'hive_bootstrap.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _hadithBase =
    'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1';

class HadithBook {
  final String id;
  final String title;
  final int lastHadithNumber;
  final Map<int, String> sections;
  final Map<int, Map<String, dynamic>> sectionDetails;

  const HadithBook({
    required this.id,
    required this.title,
    required this.lastHadithNumber,
    required this.sections,
    required this.sectionDetails,
  });

  factory HadithBook.fromJson(String id, Map<String, dynamic> json) {
    final metadata = json['metadata'] as Map<String, dynamic>;
    final rawSections =
        (metadata['sections'] as Map?)?.cast<String, dynamic>() ?? {};
    final rawDetails =
        (metadata['section_details'] as Map?)?.cast<String, dynamic>() ?? {};
    return HadithBook(
      id: id,
      title: metadata['name'] as String? ?? id,
      lastHadithNumber: metadata['last_hadithnumber'] as int? ?? 0,
      sections: rawSections.map(
        (key, value) => MapEntry(int.parse(key), value.toString()),
      ),
      sectionDetails: rawDetails.map(
        (key, value) => MapEntry(
          int.parse(key),
          (value as Map).cast<String, dynamic>(),
        ),
      ),
    );
  }
}

class HadithEntry {
  final int number;
  final String arabic;
  final String urdu;
  final String english;

  const HadithEntry({
    required this.number,
    required this.arabic,
    required this.urdu,
    required this.english,
  });
}

class HadithSectionData {
  final String title;
  final int firstNumber;
  final int lastNumber;
  final List<HadithEntry> hadiths;

  const HadithSectionData({
    required this.title,
    required this.firstNumber,
    required this.lastNumber,
    required this.hadiths,
  });
}

class HadithLibraryService {
  HadithLibraryService._();

  static final HadithLibraryService instance = HadithLibraryService._();
  static const _catalogCacheKey = 'deen_hadith_catalog_v1';
  static const _boxName = 'deen_hadith_library_v1';

  Future<Box<String>> _openBox() async {
    await HiveBootstrap.initialize();
    if (Hive.isBoxOpen(_boxName)) return Hive.box<String>(_boxName);
    return Hive.openBox<String>(_boxName);
  }

  /// Moves existing chapter/catalog cache entries out of SharedPreferences.
  /// Legacy entries are removed only after the Hive copy has been flushed.
  Future<Box<String>> _cacheBox() async {
    final box = await _openBox();
    if (box.get('legacy_migration_complete') == 'true') return box;
    final prefs = await SharedPreferences.getInstance();
    var migrated = false;
    for (final key in prefs.getKeys()) {
      if (key == _catalogCacheKey ||
          (key.startsWith('deen_hadith_') && key.endsWith('_v1'))) {
        final value = prefs.getString(key);
        if (value != null && !box.containsKey(key)) {
          await box.put(key, value);
          migrated = true;
        }
      }
    }
    if (migrated) {
      await box.flush();
      for (final key in prefs.getKeys().toList()) {
        if (key == _catalogCacheKey ||
            (key.startsWith('deen_hadith_') && key.endsWith('_v1'))) {
          await prefs.remove(key);
        }
      }
    }
    await box.put('legacy_migration_complete', 'true');
    await box.flush();
    return box;
  }

  Future<Map<String, HadithBook>> loadBooks() async {
    final box = await _cacheBox();
    final cached = box.get(_catalogCacheKey);
    if (cached != null) {
      return _buildBooks(jsonDecode(cached) as Map<String, dynamic>);
    }
    try {
      final response = await http
          .get(Uri.parse('$_hadithBase/info.json'))
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200) {
        throw Exception('Hadith catalogue HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      await box.put(_catalogCacheKey, jsonEncode(decoded));
      return _buildBooks(decoded);
    } catch (_) {
      if (cached == null) rethrow;
      return _buildBooks(jsonDecode(cached) as Map<String, dynamic>);
    }
  }

  Map<String, HadithBook> _buildBooks(Map<String, dynamic> decoded) {
    final result = <String, HadithBook>{};
    for (final id in const ['bukhari', 'muslim']) {
      final value = decoded[id];
      if (value is Map<String, dynamic>) {
        result[id] = HadithBook.fromJson(id, value);
      }
    }
    if (result.length != 2 ||
        result.values.any((book) => book.sections.isEmpty)) {
      throw const FormatException(
        'The Hadith catalogue is incomplete or has no chapter metadata.',
      );
    }
    return result;
  }

  Future<HadithSectionData> loadSection(
    String collection,
    int sectionNumber,
  ) async {
    final box = await _cacheBox();
    final cacheKey = 'deen_hadith_${collection}_${sectionNumber}_v1';
    final cached = box.get(cacheKey);
    if (cached != null) return _decodeCachedSection(cached);
    try {
      final editions = await Future.wait([
        _loadEdition('ara', collection, sectionNumber),
        _loadEdition('urd', collection, sectionNumber),
        _loadEdition('eng', collection, sectionNumber),
      ]);
      final merged = <int, Map<String, String>>{};
      const languages = ['ar', 'ur', 'en'];
      for (var i = 0; i < editions.length; i++) {
        final rows = editions[i]['hadiths'] as List? ?? const [];
        if (rows.isEmpty) {
          throw FormatException(
            'Hadith edition ${const ['ara', 'urd', 'eng'][i]} '
            'returned no entries for section $sectionNumber.',
          );
        }
        for (final row in rows) {
          final item = (row as Map).cast<String, dynamic>();
          final number = item['hadithnumber'] as int?;
          if (number == null) continue;
          final text = item['text']?.toString() ?? '';
          merged.putIfAbsent(number, () => <String, String>{})[
              languages[i]] = text;
        }
      }
      final arabicMeta =
          (editions.first['metadata'] as Map?)?.cast<String, dynamic>() ?? {};
      final sectionMap =
          (arabicMeta['section'] as Map?)?.cast<String, dynamic>() ?? {};
      final detailMap =
          (arabicMeta['section_detail'] as Map?)?.cast<String, dynamic>() ?? {};
      final detail = (detailMap[sectionNumber.toString()] as Map?)
              ?.cast<String, dynamic>() ??
          {};
      if (merged.isEmpty || !merged.values.any((texts) =>
          (texts['ar'] ?? '').trim().isNotEmpty)) {
        throw const FormatException(
          'The Arabic Hadith text is missing for this section.',
        );
      }
      final hadiths = merged.entries
          .map((entry) => HadithEntry(
                number: entry.key,
                arabic: entry.value['ar'] ?? '',
                urdu: entry.value['ur'] ?? '',
                english: entry.value['en'] ?? '',
              ))
          .toList()
        ..sort((a, b) => a.number.compareTo(b.number));
      final data = HadithSectionData(
        title: sectionMap[sectionNumber.toString()]?.toString() ?? '',
        firstNumber: detail['hadithnumber_first'] as int? ??
            (hadiths.isEmpty ? 0 : hadiths.first.number),
        lastNumber: detail['hadithnumber_last'] as int? ??
            (hadiths.isEmpty ? 0 : hadiths.last.number),
        hadiths: hadiths,
      );
      await box.put(
        cacheKey,
        jsonEncode({
          'title': data.title,
          'first': data.firstNumber,
          'last': data.lastNumber,
          'hadiths': hadiths
              .map((h) => {
                    'number': h.number,
                    'ar': h.arabic,
                    'ur': h.urdu,
                    'en': h.english,
                  })
              .toList(),
        }),
      );
      return data;
    } catch (_) {
      if (cached == null) rethrow;
      return _decodeCachedSection(cached);
    }
  }

  HadithSectionData _decodeCachedSection(String cached) {
    final decoded = jsonDecode(cached) as Map<String, dynamic>;
    final rows = decoded['hadiths'] as List? ?? const [];
    return HadithSectionData(
      title: decoded['title'] as String? ?? '',
      firstNumber: decoded['first'] as int? ?? 0,
      lastNumber: decoded['last'] as int? ?? 0,
      hadiths: rows.map((row) {
        final item = (row as Map).cast<String, dynamic>();
        return HadithEntry(
          number: item['number'] as int,
          arabic: item['ar'] as String? ?? '',
          urdu: item['ur'] as String? ?? '',
          english: item['en'] as String? ?? '',
        );
      }).toList(),
    );
  }

  /// Downloads every chapter of a selected collection and stores each
  /// Arabic/Urdu/English chapter in the local cache for offline reading.
  Future<void> downloadWholeBook(
    HadithBook book, {
    required void Function(int completed, int total) onProgress,
  }) async {
    final sections = book.sections.keys.toList()..sort();
    final total = sections.length;
    var completed = await cachedSectionCount(book.id);
    onProgress(completed.clamp(0, total), total);
    for (final section in sections) {
      if (await isSectionCached(book.id, section)) continue;
      await loadSection(book.id, section);
      completed++;
      onProgress(completed, total);
    }
  }

  Future<bool> isSectionCached(String collection, int section) async {
    final box = await _cacheBox();
    final key = 'deen_hadith_${collection}_${section}_v1';
    return box.containsKey(key);
  }

  Future<int> cachedSectionCount(String collection) async {
    final box = await _cacheBox();
    final prefix = 'deen_hadith_${collection}_';
    return box.keys
        .whereType<String>()
        .where((key) => key.startsWith(prefix) && key.endsWith('_v1'))
        .length;
  }

  Future<Map<String, dynamic>> _loadEdition(
    String language,
    String collection,
    int section,
  ) async {
    final uri = Uri.parse(
      '$_hadithBase/editions/$language-$collection/sections/$section.json',
    );
    final response =
        await http.get(uri).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw Exception('Hadith text HTTP ${response.statusCode}: $uri');
    }
    return jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>;
  }
}

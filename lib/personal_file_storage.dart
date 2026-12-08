import 'dart:typed_data';

import 'package:hive_flutter/hive_flutter.dart';

/// Cross-platform private app storage:
/// native platforms use Hive's local file backend; web uses IndexedDB.
class PersonalFileStorage {
  PersonalFileStorage._();

  static const String _boxName = 'deen_personal_files_v2';

  static Future<void> initialize() async {
    await Hive.initFlutter();
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  static Box get _box => Hive.box(_boxName);

  static Future<void> putFile(
    String id,
    Map<String, dynamic> metadata,
    Uint8List bytes,
  ) async {
    await _box.put(id, <String, dynamic>{
      ...metadata,
      'bytes': bytes,
    });
  }

  static List<Map<String, dynamic>> listFiles() {
    return _box.keys.map((key) {
      final value = Map<String, dynamic>.from(_box.get(key) as Map);
      value.remove('bytes');
      return value;
    }).toList();
  }

  static Uint8List? readBytes(String id) {
    final value = _box.get(id);
    if (value is! Map) return null;
    final bytes = value['bytes'];
    if (bytes is Uint8List) return bytes;
    if (bytes is List<int>) return Uint8List.fromList(bytes);
    return null;
  }

  static Future<void> updateMetadata(Map<String, dynamic> metadata) async {
    final id = metadata['id'] as String;
    final existing = _box.get(id);
    if (existing is! Map) return;
    await _box.put(id, <String, dynamic>{
      ...Map<String, dynamic>.from(existing),
      ...metadata,
    });
  }

  static Future<void> deleteFile(String id) => _box.delete(id);

  static Future<void> clear() => _box.clear();
}

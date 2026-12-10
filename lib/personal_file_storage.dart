import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'hive_bootstrap.dart';

/// Encrypted, cross-platform local storage for Personal Files.
///
/// Native platforms use Hive's local file backend. Web uses IndexedDB.
/// The 256-bit Hive key is stored in the platform secure-storage facility.
class PersonalFileStorage {
  PersonalFileStorage._();

  static const String _boxName = 'deen_personal_files_v3';
  static const String _legacyBoxName = 'deen_personal_files_v2';
  static const String _keyName = 'deen_personal_files_hive_key_v1';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static Future<void> initialize() async {
    await HiveBootstrap.initialize();

    final encryptedBoxExists = await Hive.boxExists(_boxName);
    var encodedKey = await _secureStorage.read(key: _keyName);

    // Never silently create a replacement key for an existing encrypted box:
    // doing so would make the user's existing documents permanently unreadable.
    if (encodedKey == null && encryptedBoxExists) {
      throw StateError(
        'The secure key for Personal Files is missing. Existing encrypted files were not changed.',
      );
    }

    if (encodedKey == null) {
      final random = Random.secure();
      final key = List<int>.generate(32, (_) => random.nextInt(256));
      encodedKey = base64Encode(key);
      await _secureStorage.write(key: _keyName, value: encodedKey);
    }

    final encryptionKey = base64Decode(encodedKey);
    if (encryptionKey.length != 32) {
      throw StateError('The Personal Files encryption key is invalid.');
    }

    // Migrate the previous unencrypted Hive v2 box into the encrypted v3 box.
    // Keep the old box until every entry has been copied and flushed.
    if (await Hive.boxExists(_legacyBoxName)) {
      final legacyBox = await Hive.openBox(_legacyBoxName);
      final legacyEntries = legacyBox.toMap();
      final encryptedBox = await Hive.openBox(
        _boxName,
        encryptionCipher: HiveAesCipher(encryptionKey),
      );
      for (final entry in legacyEntries.entries) {
        if (!encryptedBox.containsKey(entry.key)) {
          await encryptedBox.put(entry.key, entry.value);
        }
      }
      await encryptedBox.flush();
      await legacyBox.close();
      await Hive.deleteBoxFromDisk(_legacyBoxName);
    }

    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(
        _boxName,
        encryptionCipher: HiveAesCipher(encryptionKey),
      );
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

  /// Restores a complete library without deleting the current files until every
  /// incoming file has been written successfully. If a write fails, staged
  /// records are removed and the existing library remains intact.
  static Future<void> replaceAllFiles(
    List<Map<String, dynamic>> files,
  ) async {
    final existingIds = _box.keys.map((key) => key.toString()).toSet();
    final stagedIds = <String>[];

    // Stage every incoming file first. If staging fails, remove only the
    // staged copies and leave the previous library untouched.
    try {
      for (final file in files) {
        final id = file['id'] as String;
        final bytes = file['bytes'];
        if (existingIds.contains(id) || bytes is! Uint8List) {
          throw StateError('Invalid or duplicate file in restore operation.');
        }
        final metadata = Map<String, dynamic>.from(file)..remove('bytes');
        await putFile(id, metadata, bytes);
        stagedIds.add(id);
      }
      await _box.flush();
    } catch (_) {
      for (final id in stagedIds) {
        await _box.delete(id);
      }
      await _box.flush();
      rethrow;
    }

    // All new records are durable. If cleanup is interrupted, the new library
    // remains complete and any old leftovers can be cleaned up on a later run.
    for (final oldId in existingIds) {
      await _box.delete(oldId);
    }
    await _box.flush();
  }

  static Future<void> deleteFile(String id) => _box.delete(id);

  static Future<void> clear() => _box.clear();
}

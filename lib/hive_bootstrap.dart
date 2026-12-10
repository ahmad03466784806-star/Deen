import 'package:hive_flutter/hive_flutter.dart';

/// Initializes Hive once for all local-storage features.
class HiveBootstrap {
  HiveBootstrap._();

  static Future<void>? _initialization;

  static Future<void> initialize() {
    return _initialization ??= Hive.initFlutter();
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class PrayerAlarmService {
  PrayerAlarmService._();
  static final PrayerAlarmService instance = PrayerAlarmService._();

  static const _enabledKey = 'deen_prayer_alarm_enabled';
  static const _idStart = 30000000;
  static const prayerNames = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> initialize() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (error) {
      debugPrint('Timezone lookup failed: $error');
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  Future<Set<String>> enabledPrayers() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_enabledKey) ?? <String>[]).toSet();
  }

  Future<void> setPrayerEnabled(String prayer, bool enabled) async {
    final selected = await enabledPrayers();
    if (enabled) {
      selected.add(prayer);
    } else {
      selected.remove(prayer);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_enabledKey, selected.toList()..sort());
  }

  Future<bool> requestPermissions() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final notificationsAllowed =
        await android?.requestNotificationsPermission() ?? true;
    if (!notificationsAllowed) return false;
    await android?.requestExactAlarmsPermission();
    return true;
  }

  Future<void> showTestNotification() async {
    await initialize();
    await _plugin.show(
      id: 29999999,
      title: 'DEEN notifications are working',
      body: 'Prayer reminders are ready to be configured.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'deen_general_notifications_v1',
          'DEEN Notifications',
          channelDescription: 'Prayer and daily Islamic reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
    );
  }

  Future<int> scheduleEnabledPrayers({
    required Map<String, dynamic> todayTimings,
  }) async {
    await initialize();
    final enabled = await enabledPrayers();
    if (enabled.isEmpty) {
      await _cancelPrayerNotifications();
      return 0;
    }

    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble('prayer_latitude');
    final longitude = prefs.getDouble('prayer_longitude');
    final city = prefs.getString('prayer_city');
    final country = prefs.getString('prayer_country');
    final method = prefs.getInt('prayer_method') ?? 1;
    final school = prefs.getInt('prayer_school') ?? 1;
    final now = DateTime.now();
    var scheduled = 0;

    await _cancelPrayerNotifications();
    for (var offset = 0; offset < 7; offset++) {
      final date = DateTime(now.year, now.month, now.day)
          .add(Duration(days: offset));
      Map<String, dynamic> timings;
      if (offset == 0 && todayTimings.isNotEmpty) {
        timings = todayTimings;
      } else {
        try {
          timings = await _fetchTimings(
            date, latitude, longitude, city, country, method, school);
        } catch (error) {
          debugPrint('Could not load prayer times for $date: $error');
          continue;
        }
      }

      for (var index = 0; index < prayerNames.length; index++) {
        final prayer = prayerNames[index];
        if (!enabled.contains(prayer)) continue;
        final raw = timings[prayer]?.toString() ?? '';
        final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw);
        if (match == null) continue;
        final when = tz.TZDateTime(
          tz.local, date.year, date.month, date.day,
          int.parse(match.group(1)!), int.parse(match.group(2)!),
        );
        if (!when.isAfter(tz.TZDateTime.now(tz.local))) continue;

        final dayNumber = date.difference(DateTime(2020, 1, 1)).inDays;
        final id = _idStart + dayNumber * 10 + index;
        final details = const NotificationDetails(
          android: AndroidNotificationDetails(
            'deen_prayer_alarms_v1',
            'Prayer Alarms',
            channelDescription: 'Reminders for the five daily prayers',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true, presentSound: true),
        );
        try {
          await _plugin.zonedSchedule(
            id: id,
            title: 'DEEN • $prayer',
            body: 'It is time for $prayer prayer.',
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            payload: 'prayer:$prayer',
          );
        } catch (error) {
          debugPrint('Exact alarm unavailable; scheduling inexactly: $error');
          await _plugin.zonedSchedule(
            id: id,
            title: 'DEEN • $prayer',
            body: 'It is time for $prayer prayer.',
            scheduledDate: when,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: 'prayer:$prayer',
          );
        }
        scheduled++;
      }
    }
    return scheduled;
  }

  Future<Map<String, dynamic>> _fetchTimings(
    DateTime date,
    double? latitude,
    double? longitude,
    String? city,
    String? country,
    int method,
    int school,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final locationKey = latitude != null && longitude != null
        ? '${latitude.toStringAsFixed(3)}_${longitude.toStringAsFixed(3)}'
        : '${(city ?? '').toLowerCase()}_${(country ?? '').toLowerCase()}';
    final cacheKey = 'deen_alarm_times_${dateKey}_${locationKey}_${method}_${school}';
    try {
      late Uri uri;
      if (latitude != null && longitude != null) {
        final noon = DateTime(date.year, date.month, date.day, 12);
        final timestamp = noon.millisecondsSinceEpoch ~/ 1000;
        uri = Uri.https('api.aladhan.com', '/v1/timings/$timestamp', {
          'latitude': '$latitude', 'longitude': '$longitude',
          'method': '$method', 'school': '$school',
        });
      } else if (city != null && country != null) {
        final dateText = '${date.day.toString().padLeft(2, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-${date.year}';
        uri = Uri.https('api.aladhan.com', '/v1/timingsByCity/$dateText', {
          'city': city, 'country': country,
          'method': '$method', 'school': '$school',
        });
      } else {
        throw Exception('Set your prayer location before enabling alarms.');
      }
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('Prayer service HTTP ${response.statusCode}');
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['code'] != 200) {
        throw Exception('Prayer service returned an error.');
      }
      final data = json['data'] as Map<String, dynamic>;
      final timings = Map<String, dynamic>.from(data['timings'] as Map);
      await prefs.setString(cacheKey, jsonEncode(timings));
      return timings;
    } catch (_) {
      final cached = prefs.getString(cacheKey);
      if (cached != null) {
        return Map<String, dynamic>.from(jsonDecode(cached) as Map);
      }
      rethrow;
    }
  }

  Future<void> _cancelPrayerNotifications() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final item in pending) {
      if (item.id >= _idStart && item.id < _idStart + 400000) {
        await _plugin.cancel(id: item.id);
      }
    }
  }
}

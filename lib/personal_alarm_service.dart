import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'app_navigation.dart';
import 'alarm_ringing_page.dart';

class DeenAlarm {
  const DeenAlarm({required this.id, required this.label, required this.hour, required this.minute, required this.weekdays, required this.enabled});
  final int id;
  final String label;
  final int hour;
  final int minute;
  final List<int> weekdays;
  final bool enabled;
  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'hour': hour, 'minute': minute, 'weekdays': weekdays, 'enabled': enabled};
  factory DeenAlarm.fromJson(Map<String, dynamic> json) => DeenAlarm(
    id: json['id'] as int,
    label: json['label'] as String? ?? 'Alarm',
    hour: json['hour'] as int,
    minute: json['minute'] as int,
    weekdays: List<int>.from(json['weekdays'] as List? ?? const []),
    enabled: json['enabled'] as bool? ?? true,
  );
  DeenAlarm copyWith({String? label, int? hour, int? minute, List<int>? weekdays, bool? enabled}) => DeenAlarm(
    id: id, label: label ?? this.label, hour: hour ?? this.hour, minute: minute ?? this.minute,
    weekdays: weekdays ?? this.weekdays, enabled: enabled ?? this.enabled,
  );
}

class PersonalAlarmService {
  PersonalAlarmService._();
  static final instance = PersonalAlarmService._();
  static const _key = 'deen_personal_alarms_v1';
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> initialize() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final response = launchDetails?.notificationResponse;
      if (response != null) {
        await _handleNotificationResponse(response);
      }
    }
    _ready = true;
  }

  Future<void> _handleNotificationResponse(NotificationResponse response) async {
    final raw = response.payload;
    if (raw == null) return;
    Map<String, dynamic> data;
    try {
      data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return;
    }
    final alarmId = data['alarmId'] as int?;
    final label = data['label'] as String? ?? 'DEEN alarm';
    if (response.actionId == 'dismiss') {
      if (response.id != null) await _plugin.cancel(id: response.id!);
      return;
    }
    if (response.actionId == 'snooze') {
      if (response.id != null && alarmId != null) {
        await _snooze(notificationId: response.id!, alarmId: alarmId, label: label);
      }
      return;
    }
    final notificationId = response.id;
    if (notificationId == null || alarmId == null) return;
    navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => AlarmRingingPage(
          label: label,
          onSnooze: () async {
            await _snooze(notificationId: notificationId, alarmId: alarmId, label: label);
            navigatorKey.currentState?.pop();
          },
          onDismiss: () async {
            await _plugin.cancel(id: notificationId);
            navigatorKey.currentState?.pop();
          },
        ),
      ),
    );
  }

  Future<void> _snooze({
    required int notificationId,
    required int alarmId,
    required String label,
  }) async {
    await _plugin.cancel(id: notificationId);
    final snoozeId = 2000000000 + (alarmId.abs() % 100000000);
    final payload = jsonEncode({'alarmId': alarmId, 'label': label});
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'deen_personal_alarms_v1',
        'Personal Alarms',
        channelDescription: 'Personal alarms created in DEEN',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('snooze', 'Snooze 5 min', showsUserInterface: true),
          AndroidNotificationAction('dismiss', 'Dismiss', showsUserInterface: true),
        ],
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    await _plugin.zonedSchedule(
      id: snoozeId,
      title: label,
      body: 'Snoozed alarm • 5 minutes',
      scheduledDate: tz.TZDateTime.now(tz.local).add(const Duration(minutes: 5)),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final allowed = await android?.requestNotificationsPermission() ?? true;
    if (!allowed) return false;
    await android?.requestExactAlarmsPermission();
    // Android 14+ may require separate user approval for full-screen alarms.
    await android?.requestFullScreenIntentPermission();
    return true;
  }

  Future<List<DeenAlarm>> getAlarms() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final alarms = list.map((item) => DeenAlarm.fromJson(Map<String, dynamic>.from(item as Map))).toList();
      alarms.sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
      return alarms;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveAll(List<DeenAlarm> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(alarms.map((alarm) => alarm.toJson()).toList()));
  }

  int _notificationId(int id, int day) => 1000000 + (id % 1000000) * 8 + day;

  Future<void> _cancel(DeenAlarm alarm) async {
    for (var day = 0; day <= 7; day++) {
      await _plugin.cancel(id: _notificationId(alarm.id, day));
    }
  }

  Future<void> save(DeenAlarm alarm) async {
    await initialize();
    final alarms = await getAlarms();
    final index = alarms.indexWhere((item) => item.id == alarm.id);
    if (index < 0) { alarms.add(alarm); } else { alarms[index] = alarm; }
    await _saveAll(alarms);
    await _schedule(alarm);
  }

  Future<void> toggle(DeenAlarm alarm, bool enabled) => save(alarm.copyWith(enabled: enabled));

  Future<void> delete(DeenAlarm alarm) async {
    await initialize();
    await _cancel(alarm);
    final alarms = await getAlarms();
    alarms.removeWhere((item) => item.id == alarm.id);
    await _saveAll(alarms);
  }

  Future<void> _scheduleAt({required int id, required String title, required tz.TZDateTime when, required NotificationDetails details, DateTimeComponents? repeat}) async {
    // Keep the same structured payload in both exact and fallback schedules.
    // A plain string here would prevent the ringing screen and snooze actions
    // from identifying the alarm whenever exact-alarm scheduling is denied.
    final payload = jsonEncode({'alarmId': id, 'label': title});
    try {
      await _plugin.zonedSchedule(
        id: id, title: title, body: 'Your DEEN alarm is due.', scheduledDate: when,
        notificationDetails: details, androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload, matchDateTimeComponents: repeat,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: id, title: title, body: 'Your DEEN alarm is due.', scheduledDate: when,
        notificationDetails: details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload, matchDateTimeComponents: repeat,
      );
    }
  }

  Future<void> _schedule(DeenAlarm alarm) async {
    await _cancel(alarm);
    if (!alarm.enabled) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'deen_personal_alarms_v1', 'Personal Alarms',
        channelDescription: 'Personal alarms created in DEEN',
        importance: Importance.max, priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('snooze', 'Snooze 5 min', showsUserInterface: true),
          AndroidNotificationAction('dismiss', 'Dismiss', showsUserInterface: true),
        ],
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    if (alarm.weekdays.isEmpty) {
      final now = DateTime.now();
      var next = DateTime(now.year, now.month, now.day, alarm.hour, alarm.minute);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await _scheduleAt(id: _notificationId(alarm.id, 0), title: alarm.label,
        when: tz.TZDateTime.from(next, tz.local), details: details);
      return;
    }
    for (final weekday in alarm.weekdays) {
      final now = tz.TZDateTime.now(tz.local);
      var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, alarm.hour, alarm.minute);
      while (next.weekday != weekday || !next.isAfter(now)) {
        final tomorrow = next.add(const Duration(days: 1));
        next = tz.TZDateTime(tz.local, tomorrow.year, tomorrow.month, tomorrow.day, alarm.hour, alarm.minute);
      }
      await _scheduleAt(id: _notificationId(alarm.id, weekday), title: alarm.label,
        when: next, details: details, repeat: DateTimeComponents.dayOfWeekAndTime);
    }
  }
}
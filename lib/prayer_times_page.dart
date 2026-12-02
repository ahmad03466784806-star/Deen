import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'prayer_alarm_service.dart';
import 'prayer_times_service.dart';

const _pDeep = Color(0xFF062F2D);
const _pGreen = Color(0xFF0A403B);
const _pGold = Color(0xFFD9B66F);
const _pCream = Color(0xFFF4F0E6);

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key});
  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}
class _PrayerTimesPageState extends State<PrayerTimesPage> {
  final _service = PrayerTimesService.instance;
  final _alarms = PrayerAlarmService.instance;
  final _city = TextEditingController(text: 'Lahore');
  final _country = TextEditingController(text: 'Pakistan');
  late int _method;
  late int _school;
  Set<String> _enabled = {};
  bool _busy = false;
  String? _alarmMessage;

  static const _prayers = <(String, IconData)>[
    ('Fajr', Icons.nights_stay_outlined),
    ('Dhuhr', Icons.wb_sunny_outlined),
    ('Asr', Icons.sunny),
    ('Maghrib', Icons.wb_twilight),
    ('Isha', Icons.dark_mode_outlined),
  ];
  static const _displayPrayers = <(String, IconData)>[
    ('Fajr', Icons.nights_stay_outlined),
    ('Sunrise', Icons.wb_twilight),
    ('Dhuhr', Icons.wb_sunny_outlined),
    ('Asr', Icons.sunny),
    ('Maghrib', Icons.wb_twilight),
    ('Isha', Icons.dark_mode_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _method = _service.method;
    _school = _service.school;
    _service.addListener(_refresh);
    _service.initialize();
    _loadAlarmSettings();
  }

  Future<void> _loadAlarmSettings() async {
    await _alarms.initialize();
    final selected = await _alarms.enabledPrayers();
    final prefs = await SharedPreferences.getInstance();
    _city.text = prefs.getString('prayer_city') ?? _city.text;
    _country.text = prefs.getString('prayer_country') ?? _country.text;
    if (mounted) setState(() => _enabled = selected);
  }

  void _refresh() {
    if (mounted) setState(() {
      _method = _service.method;
      _school = _service.school;
    });
  }

  Future<void> _toggleAlarm(String prayer, bool enabled) async {
    setState(() {
      if (enabled) { _enabled.add(prayer); } else { _enabled.remove(prayer); }
      _busy = true;
      _alarmMessage = null;
    });
    try {
      await _alarms.setPrayerEnabled(prayer, enabled);
      if (_enabled.isEmpty) {
        await _alarms.scheduleEnabledPrayers(todayTimings: _service.timings ?? {});
        if (mounted) setState(() => _alarmMessage = 'All prayer alarms are turned off.');
        return;
      }
      final allowed = await _alarms.requestPermissions();
      if (!allowed) {
        if (mounted) setState(() => _alarmMessage =
            'Notification permission is required. Please allow it in Android settings.');
        return;
      }
      if (_service.timings == null) await _service.initialize();
      if (_service.timings == null) {
        if (mounted) setState(() => _alarmMessage =
            'Prayer times are not loaded. Set your location first.');
        return;
      }
      final count = await _alarms.scheduleEnabledPrayers(todayTimings: _service.timings!);
      if (mounted) setState(() =>
          _alarmMessage = '${count} prayer reminders scheduled for the next 7 days.');
    } catch (error) {
      if (mounted) setState(() => _alarmMessage = 'Could not schedule alarms: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendTestNotification() async {
    setState(() { _busy = true; _alarmMessage = null; });
    try {
      final allowed = await _alarms.requestPermissions();
      if (!allowed) {
        setState(() => _alarmMessage = 'Please allow notifications to continue.');
      } else {
        await _alarms.showTestNotification();
        setState(() => _alarmMessage =
            'Test notification sent. Check your phone notification tray.');
      }
    } catch (error) {
      setState(() => _alarmMessage = 'Notification test failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    await _service.useCurrentLocation();
    if (_enabled.isNotEmpty && _service.timings != null) {
      final count = await _alarms.scheduleEnabledPrayers(
        todayTimings: _service.timings!,
      );
      if (mounted) {
        setState(() => _alarmMessage =
            '$count reminders rescheduled for your current location.');
      }
    }
  }

  Future<void> _saveCalculationSettings() async {
    await _service.saveCalculationSettings(newMethod: _method, newSchool: _school);
    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble('prayer_latitude');
    final longitude = prefs.getDouble('prayer_longitude');
    if (latitude != null && longitude != null) {
      await _service.fetchByCoordinates(latitude, longitude);
    } else {
      await _service.fetchByCity(_city.text, _country.text);
    }
    if (_enabled.isNotEmpty && _service.timings != null) {
      final count = await _alarms.scheduleEnabledPrayers(todayTimings: _service.timings!);
      if (mounted) setState(() =>
          _alarmMessage = 'Prayer times updated. ${count} reminders rescheduled.');
    }
  }

  @override
  void dispose() {
    _service.removeListener(_refresh);
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _pDeep,
    appBar: AppBar(title: const Text('Prayer Times & Alarms'),
        backgroundColor: _pDeep, foregroundColor: _pCream),
    body: AnimatedBuilder(
      animation: _service,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Prayer schedule for your location',
              style: TextStyle(color: _pCream, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(_service.locationLabel, style: const TextStyle(color: _pGold)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _service.loading ? null : _useCurrentLocation,
            icon: const Icon(Icons.my_location), label: const Text('Use my current location'),
            style: OutlinedButton.styleFrom(foregroundColor: _pGold,
                side: const BorderSide(color: _pGold)),
          ),
          const SizedBox(height: 14),
          const Text('Or enter city manually',
              style: TextStyle(color: _pCream, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(controller: _city, style: const TextStyle(color: _pCream),
              decoration: const InputDecoration(labelText: 'City', hintText: 'e.g. Lahore')),
          const SizedBox(height: 10),
          TextField(controller: _country, style: const TextStyle(color: _pCream),
              decoration: const InputDecoration(labelText: 'Country', hintText: 'e.g. Pakistan')),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            initialValue: _method, dropdownColor: _pGreen,
            decoration: const InputDecoration(labelText: 'Calculation method'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('University of Islamic Sciences, Karachi')),
              DropdownMenuItem(value: 2, child: Text('ISNA')),
              DropdownMenuItem(value: 3, child: Text('Muslim World League')),
              DropdownMenuItem(value: 4, child: Text('Umm al-Qura')),
              DropdownMenuItem(value: 5, child: Text('Egyptian General Authority')),
            ],
            onChanged: (v) => setState(() => _method = v ?? 1),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            initialValue: _school, dropdownColor: _pGreen,
            decoration: const InputDecoration(labelText: 'Asr juristic method'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('Hanafi')),
              DropdownMenuItem(value: 0, child: Text('Shafi / Standard')),
            ],
            onChanged: (v) => setState(() => _school = v ?? 1),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _service.loading ? null : _saveCalculationSettings,
            icon: const Icon(Icons.calculate_outlined), label: const Text('Save settings & calculate'),
            style: FilledButton.styleFrom(backgroundColor: _pGold, foregroundColor: _pDeep),
          ),
          if (_service.loading)
            const Padding(padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator(color: _pGold))),
          if (_service.errorMessage != null)
            Padding(padding: const EdgeInsets.only(top: 12),
                child: Text(_service.errorMessage!, style: const TextStyle(color: Colors.orangeAccent))),
          if (_service.timings != null) ...[
            const SizedBox(height: 18),
            Card(
              color: _pGreen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Today’s prayer schedule',
                      style: TextStyle(color: _pGold, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(_service.hijriDate ?? '', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 10),
                  for (final prayer in _displayPrayers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(prayer.$2, color: _pGold),
                      title: Text(prayer.$1, style: const TextStyle(color: _pCream)),
                      trailing: Text('${_service.timings![prayer.$1] ?? '—'}',
                          style: const TextStyle(color: _pGold, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: _pGreen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Prayer alarms',
                      style: TextStyle(color: _pGold, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text(
                    'Turn on reminders separately for each prayer. DEEN schedules the next 7 days when enabled on Android.',
                    style: TextStyle(color: Colors.white70, height: 1.4)),
                  const SizedBox(height: 8),
                  if (kIsWeb)
                    const Text('Alarm controls are available in the Android app. Chrome is only for checking the web interface.', style: TextStyle(color: _pGold, fontSize: 12)),
                  const SizedBox(height: 8),
                  for (final prayer in _prayers)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero, activeThumbColor: _pGold,
                      title: Text(prayer.$1, style: const TextStyle(color: _pCream)),
                      secondary: Icon(prayer.$2, color: _pGold),
                      value: _enabled.contains(prayer.$1),
                      onChanged: (_busy || kIsWeb) ? null : (value) => _toggleAlarm(prayer.$1, value),
                    ),
                  OutlinedButton.icon(
                    onPressed: (_busy || kIsWeb) ? null : _sendTestNotification,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Send test notification'),
                    style: OutlinedButton.styleFrom(foregroundColor: _pGold,
                        side: const BorderSide(color: _pGold)),
                  ),
                  if (_busy)
                    const Padding(padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(color: _pGold, backgroundColor: Colors.white12)),
                  if (_alarmMessage != null)
                    Padding(padding: const EdgeInsets.only(top: 10),
                        child: Text(_alarmMessage!, style: const TextStyle(color: _pGold, fontSize: 12))),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Times are retrieved from AlAdhan. Karachi calculation method and Hanafi Asr are selected by default. Confirm local mosque timings where needed. These reminders use the phone notification sound; a full Adhan audio alarm will be added separately after device testing.',
            style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5)),
        ],
      ),
    ),
  );
}

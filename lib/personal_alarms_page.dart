import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'personal_alarm_service.dart';

const _gold = Color(0xFFD9B66F);
const _cream = Color(0xFFF4F0E6);
const _green = Color(0xFF0A403B);

class PersonalAlarmsPage extends StatefulWidget {
  const PersonalAlarmsPage({super.key});
  @override State<PersonalAlarmsPage> createState() => _PersonalAlarmsPageState();
}

class _PersonalAlarmsPageState extends State<PersonalAlarmsPage> {
  final _service = PersonalAlarmService.instance;
  List<DeenAlarm> _alarms = [];
  bool _loading = true;
  bool _busy = false;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (kIsWeb) { if (mounted) setState(() => _loading = false); return; }
    await _service.initialize();
    final values = await _service.getAlarms();
    if (!mounted) return;
    setState(() { _alarms = values; _loading = false; });
  }

  Future<void> _edit([DeenAlarm? old]) async {
    final name = TextEditingController(text: old?.label ?? 'My alarm');
    var time = TimeOfDay(hour: old?.hour ?? 7, minute: old?.minute ?? 0);
    final days = <int>{...?old?.weekdays};
    final result = await showDialog<DeenAlarm>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
        backgroundColor: _green,
        title: Text(old == null ? 'Set alarm' : 'Edit alarm', style: const TextStyle(color: _cream)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: name, maxLength: 32, style: const TextStyle(color: _cream), decoration: const InputDecoration(labelText: 'Alarm name')),
          Center(child: OutlinedButton.icon(
            onPressed: () async { final picked = await showTimePicker(context: ctx, initialTime: time); if (picked != null) refresh(() => time = picked); },
            icon: const Icon(Icons.access_time, color: _gold),
            label: Text(time.format(ctx), style: const TextStyle(color: _cream, fontSize: 24)),
          )),
          const SizedBox(height: 12),
          const Text('Repeat days', style: TextStyle(color: _cream, fontWeight: FontWeight.bold)),
          Wrap(spacing: 5, children: [
            for (var day = 1; day <= 7; day++) FilterChip(
              label: Text(const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][day - 1]),
              selected: days.contains(day),
              onSelected: (value) => refresh(() { if (value) { days.add(day); } else { days.remove(day); } }),
            ),
          ]),
          Text(days.isEmpty ? 'One-time alarm' : 'Repeats weekly on selected days', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final label = name.text.trim();
            if (label.isEmpty) return;
            Navigator.pop(ctx, DeenAlarm(
              id: old?.id ?? (DateTime.now().millisecondsSinceEpoch % 80000000) + 10000000,
              label: label, hour: time.hour, minute: time.minute,
              weekdays: days.toList()..sort(), enabled: old?.enabled ?? true,
            ));
          }, child: const Text('Save')),
        ],
      )),
    );
    name.dispose();
    if (result != null) await _save(result);
  }

  Future<void> _save(DeenAlarm alarm) async {
    setState(() => _busy = true);
    try {
      if (alarm.enabled && !kIsWeb && !await _service.requestPermission()) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please allow DEEN notifications.')));
        return;
      }
      await _service.save(alarm);
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save alarm: ' + error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(DeenAlarm alarm, bool enabled) async {
    if (enabled && !kIsWeb && !await _service.requestPermission()) return;
    setState(() => _busy = true);
    try { await _service.toggle(alarm, enabled); await _load(); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _delete(DeenAlarm alarm) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: _green, title: const Text('Delete alarm?'),
      content: Text('Delete ' + alarm.label + '?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (confirmed == true) { await _service.delete(alarm); await _load(); }
  }

  String _time(DeenAlarm alarm) => TimeOfDay(hour: alarm.hour, minute: alarm.minute).format(context);
  String _days(DeenAlarm alarm) => alarm.weekdays.isEmpty ? 'One time' : alarm.weekdays.map((day) => const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][day - 1]).join(' • ');

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF062F2D),
    appBar: AppBar(backgroundColor: const Color(0xFF062F2D), foregroundColor: _cream, title: const Text('My Alarms')),
    floatingActionButton: kIsWeb ? null : FloatingActionButton.extended(
      onPressed: _busy ? null : () => _edit(), backgroundColor: _gold, foregroundColor: const Color(0xFF062F2D),
      icon: const Icon(Icons.add_alarm), label: const Text('Add alarm'),
    ),
    body: kIsWeb
      ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Personal alarms are available in the DEEN Android app.', textAlign: TextAlign.center, style: TextStyle(color: _cream))))
      : _loading
        ? const Center(child: CircularProgressIndicator(color: _gold))
        : _alarms.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.alarm, color: _gold, size: 68),
              const SizedBox(height: 12),
              const Text('No personal alarms yet', style: TextStyle(color: _cream, fontSize: 18)),
              const SizedBox(height: 8),
              const Text('Set a time and choose repeat days.', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 14),
              FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add_alarm), label: const Text('Set first alarm')),
            ]))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 100), children: [
              const Text('PERSONAL ALARMS', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, letterSpacing: 1.4)),
              const SizedBox(height: 10),
              ..._alarms.map((alarm) => Card(
                color: _green,
                child: ListTile(
                  leading: const Icon(Icons.alarm, color: _gold, size: 30),
                  title: Text(_time(alarm), style: const TextStyle(color: _cream, fontSize: 24, fontWeight: FontWeight.bold)),
                  subtitle: Text(alarm.label + ' • ' + _days(alarm), style: const TextStyle(color: Colors.white70)),
                  onTap: () => _edit(alarm),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    PopupMenuButton<String>(
                      onSelected: (value) { if (value == 'edit') { _edit(alarm); } if (value == 'delete') { _delete(alarm); } },
                      itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                    ),
                    Switch(value: alarm.enabled, activeThumbColor: _gold, onChanged: _busy ? null : (value) => _toggle(alarm, value)),
                  ]),
                ),
              )),
              const Padding(padding: EdgeInsets.all(12), child: Text('Alarms are saved on this device. Allow notifications and exact-alarm access for timely alerts. Android battery restrictions may affect delivery.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5))),
            ]),
  );
}
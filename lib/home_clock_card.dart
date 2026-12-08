import 'dart:async';
import 'package:flutter/material.dart';
import 'personal_alarms_page.dart';
class HomeClockCard extends StatefulWidget { const HomeClockCard({super.key}); @override State<HomeClockCard> createState() => _HomeClockCardState(); }
class _HomeClockCardState extends State<HomeClockCard> {
  late DateTime _now; Timer? _timer;
  @override void initState() { super.initState(); _now = DateTime.now(); _timer = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() => _now = DateTime.now()); }); }
  @override void dispose() { _timer?.cancel(); super.dispose(); }
  String get _clock { final h = _now.hour % 12 == 0 ? 12 : _now.hour % 12; return h.toString().padLeft(2,'0') + ':' + _now.minute.toString().padLeft(2,'0') + ':' + _now.second.toString().padLeft(2,'0'); }
  String get _date { const m = ['January','February','March','April','May','June','July','August','September','October','November','December']; const d = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday']; return d[_now.weekday-1] + ', ' + _now.day.toString() + ' ' + m[_now.month-1] + ' ' + _now.year.toString(); }
  @override Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFF176B5B),Color(0xFF083A36),Color(0xFF062B2B)]),
    border: Border.all(color: const Color(0xFFD9B66F).withOpacity(.45))), child: Column(children: [
      const Row(children: [Icon(Icons.access_time, color: Color(0xFFD9B66F), size: 18), SizedBox(width: 8), Text('DEEN • DIGITAL CLOCK', style: TextStyle(color: Color(0xFFD9B66F), fontWeight: FontWeight.bold, letterSpacing: 1.4, fontSize: 11))]),
      const SizedBox(height: 3), FittedBox(fit: BoxFit.scaleDown, child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(_clock, style: const TextStyle(color: Color(0xFFF4F0E6), fontSize: 36, fontWeight: FontWeight.w300, letterSpacing: 1.5)),
        const SizedBox(width: 7), Text(_now.hour < 12 ? 'AM' : 'PM', style: const TextStyle(color: Color(0xFFD9B66F), fontWeight: FontWeight.bold))])),
      Text(_date, style: const TextStyle(color: Colors.white70, fontSize: 10)), const SizedBox(height: 5),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalAlarmsPage())),
        icon: const Icon(Icons.alarm_add, size: 17), label: const Text('Set up / Edit Alarms'), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFD9B66F), side: const BorderSide(color: Color(0xFFD9B66F)), visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), tapTargetSize: MaterialTapTargetSize.shrinkWrap))) ]));
}
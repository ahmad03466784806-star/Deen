import 'package:flutter/material.dart';

class AlarmRingingPage extends StatelessWidget {
  const AlarmRingingPage({
    super.key,
    required this.label,
    required this.onSnooze,
    required this.onDismiss,
  });

  final String label;
  final VoidCallback onSnooze;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD9B66F);
    const cream = Color(0xFFF4F0E6);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF062F2D),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.alarm_rounded, color: gold, size: 92),
                  const SizedBox(height: 28),
                  const Text(
                    'ALARM',
                    style: TextStyle(
                      color: gold,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: cream,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onSnooze,
                      icon: const Icon(Icons.snooze),
                      label: const Text('Snooze 5 minutes'),
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: const Color(0xFF062F2D),
                        padding: const EdgeInsets.symmetric(vertical: 17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onDismiss,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Dismiss alarm'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cream,
                        side: const BorderSide(color: gold),
                        padding: const EdgeInsets.symmetric(vertical: 17),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

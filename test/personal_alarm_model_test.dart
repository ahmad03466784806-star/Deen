import 'package:flutter_test/flutter_test.dart';
import 'package:deen/personal_alarm_service.dart';

void main() {
  group('DeenAlarm.fromJson', () {
    test('parses a valid one-time alarm', () {
      final alarm = DeenAlarm.fromJson({
        'id': 123,
        'label': '  Fajr  ',
        'hour': 5,
        'minute': 15,
        'weekdays': <int>[],
        'enabled': true,
      });

      expect(alarm.id, 123);
      expect(alarm.label, 'Fajr');
      expect(alarm.hour, 5);
      expect(alarm.minute, 15);
      expect(alarm.weekdays, isEmpty);
      expect(alarm.enabled, isTrue);
    });

    test('normalizes and sorts repeated weekdays', () {
      final alarm = DeenAlarm.fromJson({
        'id': 1,
        'hour': 7,
        'minute': 30,
        'weekdays': [5, 1, 5, 3],
      });

      expect(alarm.weekdays, [1, 3, 5]);
      expect(alarm.enabled, isTrue);
    });

    test('rejects out-of-range time values', () {
      expect(
        () => DeenAlarm.fromJson({
          'id': 1,
          'hour': 24,
          'minute': 0,
          'weekdays': <int>[],
        }),
        throwsFormatException,
      );
      expect(
        () => DeenAlarm.fromJson({
          'id': 1,
          'hour': 10,
          'minute': 60,
          'weekdays': <int>[],
        }),
        throwsFormatException,
      );
    });

    test('rejects invalid weekdays and empty labels', () {
      expect(
        () => DeenAlarm.fromJson({
          'id': 1,
          'label': 'Alarm',
          'hour': 10,
          'minute': 0,
          'weekdays': [0, 8],
        }),
        throwsFormatException,
      );
      expect(
        () => DeenAlarm.fromJson({
          'id': 1,
          'label': '  ',
          'hour': 10,
          'minute': 0,
          'weekdays': <int>[],
        }),
        throwsFormatException,
      );
    });
  });
}

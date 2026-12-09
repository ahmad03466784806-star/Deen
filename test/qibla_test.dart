import 'package:flutter_test/flutter_test.dart';
import 'package:deen/main.dart';

void main() {
  group('calculateQiblaBearing', () {
    test('returns a bearing in the 0 to 360 degree range', () {
      final bearing = calculateQiblaBearing(31.5204, 74.3587);
      expect(bearing, greaterThanOrEqualTo(0));
      expect(bearing, lessThan(360));
    });

    test('calculates the known Lahore-to-Kaaba bearing', () {
      expect(calculateQiblaBearing(31.5204, 74.3587), closeTo(260.4, 0.2));
    });

    test('rejects invalid coordinates', () {
      expect(() => calculateQiblaBearing(91, 74), throwsArgumentError);
      expect(() => calculateQiblaBearing(31, 181), throwsArgumentError);
      expect(() => calculateQiblaBearing(double.nan, 74), throwsArgumentError);
    });
  });
}

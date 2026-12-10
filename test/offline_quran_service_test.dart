import 'package:flutter_test/flutter_test.dart';
import 'package:deen/offline_quran_service.dart';

void main() {
  group('OfflineQuranService input validation', () {
    test('rejects Surah numbers below one before opening storage', () async {
      await expectLater(
        OfflineQuranService.instance.loadSurah(0),
        throwsRangeError,
      );
    });

    test('rejects Surah numbers above 114 before opening storage', () async {
      await expectLater(
        OfflineQuranService.instance.loadSurah(115),
        throwsRangeError,
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:deen/hadith_library_service.dart';

void main() {
  group('HadithBook metadata', () {
    test('parses collection name, chapter labels and chapter ranges', () {
      final book = HadithBook.fromJson('bukhari', {
        'metadata': {
          'name': 'Sahih al-Bukhari',
          'last_hadithnumber': 7563,
          'sections': {'1': 'Revelation', '2': 'Belief'},
          'section_details': {
            '1': {'hadithnumber_first': 1, 'hadithnumber_last': 7},
            '2': {'hadithnumber_first': 8, 'hadithnumber_last': 58},
          },
        },
      });

      expect(book.id, 'bukhari');
      expect(book.title, 'Sahih al-Bukhari');
      expect(book.lastHadithNumber, 7563);
      expect(book.sections[1], 'Revelation');
      expect(book.sections[2], 'Belief');
      expect(book.sectionDetails[1]?['hadithnumber_first'], 1);
      expect(book.sectionDetails[2]?['hadithnumber_last'], 58);
    });

    test('uses safe defaults when optional metadata is missing', () {
      final book = HadithBook.fromJson('muslim', {
        'metadata': {'sections': <String, String>{}},
      });

      expect(book.title, 'muslim');
      expect(book.lastHadithNumber, 0);
      expect(book.sections, isEmpty);
      expect(book.sectionDetails, isEmpty);
    });
  });
}

import 'package:book_library/util/search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Devanagari and English spellings match', () {
    expect(matchesQuery('श्रीमद्भगवद्गीता Bhagavad Gita', 'gita'), isTrue);
    expect(matchesQuery('श्रीमद्भगवद्गीता', 'geeta'), isTrue);
    expect(matchesQuery('Bhagavad Gita', 'गीता'), isTrue);
    expect(matchesQuery('चरक संहिता', 'charak'), isTrue);
    expect(matchesQuery('Charaka Samhita', 'चरक'), isTrue);
    expect(matchesQuery('गोस्वामी तुलसीदास', 'tulsidas'), isTrue);
    expect(matchesQuery('Ayurveda', 'आयुर्वेद'), isTrue);
    expect(matchesQuery('Yoga Sutras', 'योग'), isTrue);
    expect(matchesQuery('Hanuman Chalisa', 'हनुमान'), isTrue);
    expect(matchesQuery('Gītā', 'gita'), isTrue);
    expect(matchesQuery('Charaka Samhita', 'yoga'), isFalse);
  });
}

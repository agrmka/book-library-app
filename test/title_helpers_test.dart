import 'package:book_library/models/book.dart';
import 'package:book_library/util/search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('file name becomes a readable title', () {
    expect(titleFromFileName('Charaka_samhita-vol-1.pdf'), 'Charaka Samhita Vol 1');
    expect(titleFromFileName('gita-pravachan-vinoba.PDF'), 'Gita Pravachan Vinoba');
    expect(titleFromFileName('चरक_संहिता.pdf'), 'चरक संहिता');
  });

  test('Devanagari title gets an English-letter version', () {
    expect(romanTitle('चरक संहिता'), isNotEmpty);
    expect(romanTitle('योग').toLowerCase(), startsWith('yog'));
  });

  test('Devanagari title shows first, English underneath', () {
    final b = Book(
      id: '1',
      titleEn: 'Charaka Samhita',
      titleHi: 'चरक संहिता',
      authorEn: 'Charaka',
      language: 'Sanskrit',
      category: 'Ayurveda',
      fileUrl: '',
      addedAt: DateTime(2026),
    );
    expect(b.displayTitle(), 'चरक संहिता');
    expect(b.secondaryTitle, 'Charaka Samhita');
    final e = Book(
      id: '2',
      titleEn: 'Practical Vedanta',
      authorEn: 'Swami Vivekananda',
      language: 'English',
      category: 'Vedanta',
      fileUrl: '',
      addedAt: DateTime(2026),
    );
    expect(e.displayTitle(), 'Practical Vedanta');
    expect(e.secondaryTitle, '');
  });
}

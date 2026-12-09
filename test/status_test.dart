import 'package:book_library/admin/authors_page.dart';
import 'package:book_library/models/book.dart';
import 'package:flutter_test/flutter_test.dart';

Book _b({
  String author = 'Charaka',
  String titleHi = 'चरक संहिता',
  String cover = 'x',
  String title = 'Charaka Samhita',
}) => Book(
  id: '1',
  titleEn: title,
  titleHi: titleHi,
  authorEn: author,
  language: 'Sanskrit',
  category: 'Ayurveda',
  fileUrl: '',
  coverUrl: cover,
  addedAt: DateTime(2026),
);

void main() {
  test('status round-trips and keeps hidden in step', () {
    final d = _b().withStatus(BookStatus.draft);
    expect(d.hidden, isTrue);
    expect(d.status, BookStatus.draft);
    expect(Book.fromJson(d.toJson()).status, BookStatus.draft);
    expect(_b().withStatus(BookStatus.hidden).status, BookStatus.hidden);
    expect(d.withStatus(BookStatus.live).hidden, isFalse);
  });

  test('missing info is flagged', () {
    expect(_b().missing, isEmpty);
    expect(_b(author: 'NA').missing, contains('Author'));
    expect(_b(cover: '').missing, isEmpty); // a drawn cover is fine
    expect(_b(title: 'scan_0042').missing, contains('Title check'));
  });

  test('author duplicates ignore titles like Swami', () {
    expect(authorKey('Swami Vivekananda'), authorKey('Vivekanand'));
    expect(authorKey('Adi Shankaracharya'), authorKey('Shankaracharya'));
  });
}

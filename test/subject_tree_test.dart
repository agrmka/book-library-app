import 'package:book_library/models/book.dart';
import 'package:book_library/models/subject.dart';
import 'package:flutter_test/flutter_test.dart';

Book _b(String id, List<String> tags, {String category = ''}) => Book(
  id: id,
  titleEn: id,
  authorEn: 'A',
  language: 'Sanskrit',
  category: category,
  tags: tags,
  fileUrl: '',
  addedAt: DateTime(2026),
);

void main() {
  final tree = SubjectTree(const [
    Subject(id: 'ay', nameEn: 'Ayurveda', tags: ['Ayurveda'], sort: 1),
    Subject(id: 'cl', parentId: 'ay', nameEn: 'Classical texts', tags: ['Classical'], sort: 1),
    Subject(id: 'ch', parentId: 'cl', nameEn: 'Charaka', tags: ['Charaka'], sort: 1),
    Subject(id: 've', nameEn: 'Vedanta', tags: ['Vedanta', 'Advaita'], sort: 2),
  ]);
  final books = [
    _b('charaka', ['charaka']), // only the deepest tag, lower case
    _b('herbs', ['Ayurveda', 'Herbs']),
    _b('gita-commentary', ['Advaita', 'Classical']),
    _b('untagged', []),
  ];

  test('a subject collects its own and its branches\' books', () {
    final ids = tree.booksFor(tree.byId('ay')!, books).map((b) => b.id);
    expect(ids, containsAll(['charaka', 'herbs', 'gita-commentary']));
    expect(tree.booksFor(tree.byId('ch')!, books).map((b) => b.id), ['charaka']);
  });

  test('a book can sit under several subjects', () {
    final tops = tree.topLevelFor(books[2]).map((s) => s.nameEn);
    expect(tops, ['Ayurveda', 'Vedanta']);
  });

  test('books no subject collects are "Other books"', () {
    expect(tree.otherBooks(books).map((b) => b.id), ['untagged']);
  });

  test('depth and path', () {
    final ch = tree.byId('ch')!;
    expect(tree.depth(ch), 3);
    expect(tree.pathTo(ch).map((s) => s.id), ['ay', 'cl', 'ch']);
  });

  test('old categories still work before the database update', () {
    final legacy = SubjectTree.fromCategories(['Yoga']);
    expect(legacy.legacy, isTrue);
    expect(legacy.booksFor(legacy.topLevel.first, [_b('x', [], category: 'Yoga')]).length, 1);
    // The new tree ignores the old category.
    expect(tree.otherBooks([_b('y', [], category: 'Ayurveda')]).length, 1);
  });

  test('spelling variants of a tag are spotted', () {
    expect(similarTags('Ayurveda', 'Ayurved'), isTrue);
    expect(similarTags('Upanishad', 'Upnishad'), isTrue);
    expect(similarTags('Stotras', 'Stotra'), isTrue);
    expect(similarTags('Yoga', 'Yogi'), isFalse);
    expect(similarTags('Vedanta', 'Vedas'), isFalse);
    expect(similarTags('Classical', 'Commentary'), isFalse);
  });
}

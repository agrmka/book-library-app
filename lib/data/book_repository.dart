import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';
import 'sample_books.dart';

/// Where the catalogue comes from.
///
/// Phase 1 uses [LocalBookRepository] (placeholder books stored on the
/// device). Phase 2 adds a Supabase version with the same methods, so the
/// screens do not change.
abstract class BookRepository {
  Future<List<Book>> fetchBooks();
  Future<void> saveBook(Book book);
  Future<void> deleteBook(String id);
  Future<List<String>> fetchCategories();
  Future<void> addCategory(String name);
  Future<void> renameCategory(String from, String to);
  Future<void> deleteCategory(String name);

  /// Change an author's spelling on every one of their books. Renaming to
  /// an existing author merges the two.
  Future<void> renameAuthor(String fromEn, String toEn, String toHi);

  /// Only the sample library can be reset.
  bool get canReset;
  Future<void> resetToSamples();
}

/// A random id (UUID v4) for a new book.
String newId() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i) => b[i].toRadixString(16).padLeft(2, '0');
  final x = List.generate(16, h).join();
  return '${x.substring(0, 8)}-${x.substring(8, 12)}-${x.substring(12, 16)}-${x.substring(16, 20)}-${x.substring(20)}';
}

class LocalBookRepository implements BookRepository {
  static const _booksKey = 'catalogue.books.v1';
  static const _catsKey = 'catalogue.categories.v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<List<Book>> fetchBooks() async {
    final p = await _prefs;
    final raw = p.getString(_booksKey);
    if (raw == null) return List.of(sampleBooks);
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(Book.fromJson).toList();
  }

  Future<void> _writeAll(List<Book> books) async {
    final p = await _prefs;
    await p.setString(_booksKey, jsonEncode(books.map((b) => b.toJson()).toList()));
  }

  @override
  Future<void> saveBook(Book book) async {
    final books = await fetchBooks();
    final i = books.indexWhere((b) => b.id == book.id);
    if (i >= 0) {
      books[i] = book;
    } else {
      books.add(book);
    }
    await _writeAll(books);
  }

  @override
  Future<void> deleteBook(String id) async {
    final books = await fetchBooks()
      ..removeWhere((b) => b.id == id);
    await _writeAll(books);
  }

  @override
  Future<List<String>> fetchCategories() async {
    final p = await _prefs;
    return p.getStringList(_catsKey) ?? List.of(defaultCategories);
  }

  Future<void> _saveCats(List<String> c) async => (await _prefs).setStringList(_catsKey, c);

  @override
  Future<void> addCategory(String name) async {
    final c = await fetchCategories();
    if (!c.contains(name)) await _saveCats([...c, name]);
  }

  @override
  Future<void> renameCategory(String from, String to) async {
    final c = await fetchCategories();
    await _saveCats([for (final x in c) x == from ? to : x]);
    for (final b in (await fetchBooks()).where((b) => b.category == from)) {
      await saveBook(b.copyWith(category: to));
    }
  }

  @override
  Future<void> deleteCategory(String name) async {
    final c = await fetchCategories();
    await _saveCats(c.where((x) => x != name).toList());
  }

  @override
  Future<void> renameAuthor(String fromEn, String toEn, String toHi) async {
    final books = await fetchBooks();
    await _writeAll([for (final b in books) b.authorEn == fromEn ? b.copyWith(authorEn: toEn, authorHi: toHi) : b]);
  }

  @override
  bool get canReset => true;

  @override
  Future<void> resetToSamples() async {
    final p = await _prefs;
    await p.remove(_booksKey);
    await p.remove(_catsKey);
  }
}

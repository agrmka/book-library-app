import 'dart:convert';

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
  Future<void> saveCategories(List<String> categories);
  Future<void> resetToSamples();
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
    final books = await fetchBooks()..removeWhere((b) => b.id == id);
    await _writeAll(books);
  }

  @override
  Future<List<String>> fetchCategories() async {
    final p = await _prefs;
    return p.getStringList(_catsKey) ?? List.of(defaultCategories);
  }

  @override
  Future<void> saveCategories(List<String> categories) async {
    final p = await _prefs;
    await p.setStringList(_catsKey, categories);
  }

  @override
  Future<void> resetToSamples() async {
    final p = await _prefs;
    await p.remove(_booksKey);
    await p.remove(_catsKey);
  }
}

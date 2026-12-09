import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/book.dart';
import 'book_repository.dart';

/// The real online library: catalogue in Supabase, files in Cloudflare R2.
/// Readers use it without logging in; the database rules only show them
/// visible books. Admin changes need an admin login.
class SupabaseBookRepository implements BookRepository {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  Future<List<Book>> fetchBooks() async {
    final rows = await _db.from('books').select().order('added_at', ascending: false);
    return rows.map(Book.fromJson).toList();
  }

  @override
  Future<void> saveBook(Book book) async {
    final row = book.toJson()
      ..remove('added_at')
      ..['updated_at'] = DateTime.now().toUtc().toIso8601String();
    await _db.from('books').upsert(row);
  }

  @override
  Future<void> deleteBook(String id) async {
    await _db.from('books').delete().eq('id', id);
  }

  @override
  Future<List<String>> fetchCategories() async {
    final rows = await _db.from('categories').select('name').order('sort').order('name');
    return rows.map((r) => r['name'] as String).toList();
  }

  @override
  Future<void> addCategory(String name) async {
    final rows = await _db.from('categories').select('sort').order('sort', ascending: false).limit(1);
    final next = rows.isEmpty ? 1 : (rows.first['sort'] as int) + 1;
    await _db.from('categories').insert({'name': name, 'sort': next});
  }

  /// Books follow automatically ("on update cascade" in the database).
  @override
  Future<void> renameCategory(String from, String to) async {
    await _db.from('categories').update({'name': to}).eq('name', from);
  }

  @override
  Future<void> deleteCategory(String name) async {
    await _db.from('categories').delete().eq('name', name);
  }

  @override
  bool get canReset => false;

  @override
  Future<void> resetToSamples() async {}
}

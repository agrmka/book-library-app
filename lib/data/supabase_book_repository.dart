import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/book.dart';
import '../models/subject.dart';
import 'book_repository.dart';

/// The real online library: catalogue in Supabase, files in Cloudflare R2.
/// Readers use it without logging in; the database rules only show them
/// visible books. Admin changes need an admin login.
class SupabaseBookRepository implements BookRepository {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  Future<List<Book>> fetchBooks() async {
    final rows = await _db.from('books').select().order('added_at', ascending: false);
    if (rows.isNotEmpty) statusColumnMissing = !rows.first.containsKey('status');
    if (rows.isNotEmpty) sourceColumnsMissing = !rows.first.containsKey('catalogue_id');
    return rows.map(Book.fromJson).toList();
  }

  @override
  Future<void> saveBook(Book book) async {
    final row = book.toJson()
      ..remove('added_at')
      ..['updated_at'] = DateTime.now().toUtc().toIso8601String();
    if (statusColumnMissing) row.remove('status');
    if (sourceColumnsMissing) Book.sourceColumns.forEach(row.remove);
    try {
      await _db.from('books').upsert(row);
    } on PostgrestException catch (e) {
      // Database not yet updated with supabase/006_book_sources.sql:
      // save without the source and rights details.
      if (!sourceColumnsMissing && Book.sourceColumns.any((c) => e.message.contains(c))) {
        sourceColumnsMissing = true;
        return saveBook(book);
      }
      // Database not yet updated with supabase/003_book_status.sql:
      // save without the status (Draft then behaves like Hidden).
      if (row.containsKey('status') && e.message.contains('status')) {
        statusColumnMissing = true;
        row.remove('status');
        await _db.from('books').upsert(row);
      } else {
        rethrow;
      }
    }
  }

  /// True when the database does not have the source/rights columns yet.
  static bool sourceColumnsMissing = false;

  /// True when the database does not have the "status" column yet.
  static bool statusColumnMissing = false;

  @override
  Future<void> renameAuthor(String fromEn, String toEn, String toHi) async {
    await _db
        .from('books')
        .update({'author_en': toEn, 'author_hi': toHi, 'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('author_en', fromEn);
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
  Future<List<Subject>?> fetchSubjects() async {
    try {
      final rows = await _db.from('subjects').select().order('sort');
      subjectsTableMissing = false;
      return rows.map(Subject.fromJson).toList();
    } on PostgrestException catch (e) {
      // supabase/004_subject_tree.sql not run yet.
      if (e.code == '42P01' || e.code == 'PGRST205' || e.message.contains('subjects')) {
        subjectsTableMissing = true;
        return null;
      }
      rethrow;
    }
  }

  /// True when the database does not have the subject tree yet.
  static bool subjectsTableMissing = false;

  @override
  Future<void> saveSubjects(List<Subject> subjects) async {
    if (subjects.isEmpty) return;
    await _db.from('subjects').upsert(subjects.map((s) => s.toJson()).toList());
  }

  @override
  Future<void> deleteSubjects(List<String> ids) async {
    if (ids.isEmpty) return;
    await _db.from('subjects').delete().inFilter('id', ids);
  }

  @override
  bool get canReset => false;

  @override
  Future<void> resetToSamples() async {}
}

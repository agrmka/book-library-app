import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../data/book_repository.dart';
import '../models/book.dart';

/// Admin-side state: who is signed in, the catalogue, categories, team.
///
/// Online mode (Phase 2): real Supabase sign-in; the database rules enforce
/// roles, and uploads go to Cloudflare R2 through the sign-upload function.
/// Sample mode (Phase 1): demo accounts kept in this browser only.
class AdminState extends ChangeNotifier {
  AdminState(this.repo);
  final BookRepository repo;

  bool get online => useOnlineLibrary;
  SupabaseClient get _sb => Supabase.instance.client;

  AdminUser? user;
  List<Book> books = [];
  List<String> categories = [];
  List<AdminUser> team = [];
  bool loading = true;
  String? error;

  bool get isSuperAdmin => user?.role == AdminRole.superAdmin;

  // ---------- Sample-mode demo accounts ----------
  static const _teamKey = 'admin.team.v1';
  static const _demoPasswords = {'admin@granthalaya.app': 'admin123', 'editor@granthalaya.app': 'editor123'};

  Future<void> load() async {
    if (online) {
      final u = _sb.auth.currentUser;
      if (u != null) await _loadMember(u.id);
    } else {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_teamKey);
      team = raw == null
          ? [
              const AdminUser(email: 'admin@granthalaya.app', name: 'Manish (Super-admin)', role: AdminRole.superAdmin),
              const AdminUser(email: 'editor@granthalaya.app', name: 'Demo Editor', role: AdminRole.editor),
            ]
          : (jsonDecode(raw) as List).map((e) => AdminUser.fromJson(e as Map<String, dynamic>)).toList();
      final signedIn = p.getString('admin.session');
      if (signedIn != null) user = team.where((u) => u.email == signedIn).firstOrNull;
    }
    await refresh();
  }

  Future<void> _loadMember(String userId) async {
    final row = await _sb.from('admin_members').select().eq('user_id', userId).maybeSingle();
    user = row == null ? null : AdminUser.fromRow(row);
  }

  Future<void> refresh() async {
    try {
      books = await repo.fetchBooks();
      categories = await repo.fetchCategories();
      if (online && isSuperAdmin) {
        final rows = await _sb.from('admin_members').select().order('email');
        team = rows.map(AdminUser.fromRow).toList();
      }
      error = null;
    } catch (e) {
      error = 'Could not load the library: $e';
    }
    loading = false;
    notifyListeners();
  }

  /// Returns an error message, or null when signed in.
  Future<String?> signIn(String email, String password) async {
    final e = email.trim().toLowerCase();
    if (online) {
      try {
        final res = await _sb.auth.signInWithPassword(email: e, password: password);
        await _loadMember(res.user!.id);
        if (user == null) {
          await _sb.auth.signOut();
          return 'This account is not on the admin team.';
        }
        await refresh();
        return null;
      } on AuthException catch (err) {
        return err.message == 'Invalid login credentials' ? 'Wrong email or password.' : err.message;
      } catch (err) {
        return 'Could not sign in: $err';
      }
    }
    final u = team.where((u) => u.email == e).firstOrNull;
    if (u == null) return 'No admin account with this email.';
    final expected = _demoPasswords[e] ?? 'editor123';
    if (password != expected) return 'Wrong password.';
    user = u;
    (await SharedPreferences.getInstance()).setString('admin.session', e);
    notifyListeners();
    return null;
  }

  Future<void> signOut() async {
    if (online) await _sb.auth.signOut();
    user = null;
    (await SharedPreferences.getInstance()).remove('admin.session');
    notifyListeners();
  }

  /// Online mode: change your own password. Returns an error or null.
  Future<String?> changePassword(String newPassword) async {
    if (newPassword.length < 10) return 'Use at least 10 characters.';
    try {
      await _sb.auth.updateUser(UserAttributes(password: newPassword));
      return null;
    } on AuthException catch (e) {
      return e.message;
    }
  }

  // ---------- Books ----------
  Future<void> saveBook(Book b) async {
    await repo.saveBook(b);
    await refresh();
  }

  Future<void> deleteBook(String id) async {
    await repo.deleteBook(id);
    await refresh();
  }

  Future<void> setHidden(Book b, bool hidden) => saveBook(b.copyWith(hidden: hidden));

  /// Save several changed books, then reload once.
  Future<void> saveMany(Iterable<Book> changed) async {
    for (final b in changed) {
      await repo.saveBook(b);
    }
    await refresh();
  }

  Future<void> deleteMany(Iterable<String> ids) async {
    for (final id in ids) {
      await repo.deleteBook(id);
    }
    await refresh();
  }

  /// Authors with their Devanagari spelling and number of books.
  List<({String en, String hi, int count})> get authorList {
    final m = <String, ({String en, String hi, int count})>{};
    for (final b in books) {
      final cur = m[b.authorEn];
      m[b.authorEn] = (
        en: b.authorEn,
        hi: (cur?.hi.isNotEmpty ?? false) ? cur!.hi : b.authorHi,
        count: (cur?.count ?? 0) + 1,
      );
    }
    return m.values.toList()..sort((a, b) => a.en.toLowerCase().compareTo(b.en.toLowerCase()));
  }

  Future<void> renameAuthor(String fromEn, String toEn, String toHi) async {
    await repo.renameAuthor(fromEn, toEn.trim(), toHi.trim());
    await refresh();
  }

  String newBookId() => newId();

  /// Online mode: upload a book PDF ('book') or cover PNG ('cover') to R2.
  /// Returns the public link to store with the book.
  Future<String> uploadFile(String kind, Uint8List bytes, {void Function(String)? onStatus}) async {
    onStatus?.call(kind == 'book' ? 'Preparing upload…' : 'Uploading cover…');
    final res = await _sb.functions.invoke('sign-upload', body: {'kind': kind});
    final data = res.data as Map<String, dynamic>;
    if (data['uploadUrl'] == null) throw Exception(data['error'] ?? 'Upload was refused');
    onStatus?.call(
      kind == 'book' ? 'Uploading book (${(bytes.length / 1048576).toStringAsFixed(1)} MB)…' : 'Uploading cover…',
    );
    final put = await http.put(
      Uri.parse(data['uploadUrl'] as String),
      headers: {'Content-Type': data['contentType'] as String},
      body: bytes,
    );
    if (put.statusCode >= 300) throw Exception('Storage refused the upload (${put.statusCode})');
    return data['publicUrl'] as String;
  }

  List<String> get allTags => <String>{for (final b in books) ...b.tags}.toList()..sort();
  List<String> get allAuthors => <String>{for (final b in books) b.authorEn}.toList()..sort();

  String? authorHiFor(String authorEn) =>
      books.where((b) => b.authorEn == authorEn && b.authorHi.isNotEmpty).map((b) => b.authorHi).firstOrNull;

  // ---------- Categories (super-admin) ----------
  Future<void> addCategory(String name) async {
    name = name.trim();
    if (name.isEmpty || categories.contains(name)) return;
    await repo.addCategory(name);
    await refresh();
  }

  Future<void> renameCategory(String from, String to) async {
    to = to.trim();
    if (to.isEmpty || categories.contains(to)) return;
    await repo.renameCategory(from, to);
    await refresh();
  }

  Future<void> deleteCategory(String name) async {
    await repo.deleteCategory(name);
    await refresh();
  }

  // ---------- Team (super-admin) ----------
  Future<void> _saveTeam() async {
    (await SharedPreferences.getInstance()).setString(_teamKey, jsonEncode(team.map((u) => u.toJson()).toList()));
    notifyListeners();
  }

  /// Returns (error, temporaryPassword). Online mode creates a real login
  /// with a temporary password for you to pass on.
  Future<(String?, String?)> addMember(String email, String name, AdminRole role) async {
    final e = email.trim().toLowerCase();
    if (!e.contains('@')) return ('Enter a valid email.', null);
    if (team.any((u) => u.email == e)) return ('This person is already on the team.', null);
    if (online) {
      try {
        final res = await _sb.functions.invoke(
          'manage-team',
          body: {
            'action': 'add',
            'email': e,
            'name': name,
            'role': role == AdminRole.superAdmin ? 'super_admin' : 'editor',
          },
        );
        final data = res.data as Map<String, dynamic>;
        if (data['error'] != null) return (data['error'] as String, null);
        await refresh();
        return (null, data['tempPassword'] as String?);
      } catch (err) {
        return ('Could not add: $err', null);
      }
    }
    team = [...team, AdminUser(email: e, name: name.trim().isEmpty ? e : name.trim(), role: role)];
    await _saveTeam();
    return (null, 'editor123');
  }

  Future<String?> removeMember(AdminUser u) async {
    if (u.email == user?.email) return "You can't remove yourself.";
    if (online) {
      try {
        final res = await _sb.functions.invoke('manage-team', body: {'action': 'remove', 'user_id': u.id});
        final data = res.data as Map<String, dynamic>;
        if (data['error'] != null) return data['error'] as String;
        await refresh();
        return null;
      } catch (err) {
        return 'Could not remove: $err';
      }
    }
    team = team.where((x) => x.email != u.email).toList();
    await _saveTeam();
    return null;
  }

  Future<void> resetDemoData() async {
    await repo.resetToSamples();
    await refresh();
  }
}

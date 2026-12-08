import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/book_repository.dart';
import '../models/book.dart';

/// Admin-side state: who is signed in, the catalogue, categories, team.
///
/// PHASE 1 (now): demo sign-in with accounts stored in this browser only.
/// PHASE 2: replaced by Supabase sign-in (real passwords, email reset),
/// with roles enforced on the server, not just hidden in the screens.
class AdminState extends ChangeNotifier {
  AdminState(this.repo);
  final BookRepository repo;

  AdminUser? user;
  List<Book> books = [];
  List<String> categories = [];
  List<AdminUser> team = [];
  bool loading = true;

  bool get isSuperAdmin => user?.role == AdminRole.superAdmin;

  static const _teamKey = 'admin.team.v1';
  static const _demoPasswords = {
    'admin@granthalaya.app': 'admin123',
    'editor@granthalaya.app': 'editor123',
  };

  Future<void> load() async {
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
    await refresh();
  }

  Future<void> refresh() async {
    books = await repo.fetchBooks();
    categories = await repo.fetchCategories();
    loading = false;
    notifyListeners();
  }

  /// Returns an error message, or null when signed in.
  Future<String?> signIn(String email, String password) async {
    final e = email.trim().toLowerCase();
    final u = team.where((u) => u.email == e).firstOrNull;
    if (u == null) return 'No admin account with this email.';
    // Demo: invited editors use the password "editor123" until Phase 2.
    final expected = _demoPasswords[e] ?? 'editor123';
    if (password != expected) return 'Wrong password.';
    user = u;
    (await SharedPreferences.getInstance()).setString('admin.session', e);
    notifyListeners();
    return null;
  }

  Future<void> signOut() async {
    user = null;
    (await SharedPreferences.getInstance()).remove('admin.session');
    notifyListeners();
  }

  // ---- Books ----
  Future<void> saveBook(Book b) async {
    await repo.saveBook(b);
    await refresh();
  }

  Future<void> deleteBook(String id) async {
    await repo.deleteBook(id);
    await refresh();
  }

  Future<void> setHidden(Book b, bool hidden) => saveBook(b.copyWith(hidden: hidden));

  String newBookId() => 'b${DateTime.now().millisecondsSinceEpoch}';

  List<String> get allTags {
    final s = <String>{for (final b in books) ...b.tags}.toList()..sort();
    return s;
  }

  List<String> get allAuthors {
    final s = <String>{for (final b in books) b.authorEn}.toList()..sort();
    return s;
  }

  String? authorHiFor(String authorEn) =>
      books.where((b) => b.authorEn == authorEn && b.authorHi.isNotEmpty).map((b) => b.authorHi).firstOrNull;

  // ---- Categories (super-admin) ----
  Future<void> addCategory(String name) async {
    if (name.trim().isEmpty || categories.contains(name.trim())) return;
    categories = [...categories, name.trim()];
    await repo.saveCategories(categories);
    notifyListeners();
  }

  Future<void> renameCategory(String from, String to) async {
    to = to.trim();
    if (to.isEmpty || categories.contains(to)) return;
    categories = [for (final c in categories) c == from ? to : c];
    await repo.saveCategories(categories);
    for (final b in books.where((b) => b.category == from)) {
      await repo.saveBook(b.copyWith(category: to));
    }
    await refresh();
  }

  Future<void> deleteCategory(String name) async {
    categories = categories.where((c) => c != name).toList();
    await repo.saveCategories(categories);
    notifyListeners();
  }

  // ---- Team (super-admin) ----
  Future<void> _saveTeam() async {
    (await SharedPreferences.getInstance()).setString(_teamKey, jsonEncode(team.map((u) => u.toJson()).toList()));
    notifyListeners();
  }

  Future<String?> addMember(String email, String name, AdminRole role) async {
    final e = email.trim().toLowerCase();
    if (!e.contains('@')) return 'Enter a valid email.';
    if (team.any((u) => u.email == e)) return 'This person is already on the team.';
    team = [...team, AdminUser(email: e, name: name.trim().isEmpty ? e : name.trim(), role: role)];
    await _saveTeam();
    return null;
  }

  Future<void> removeMember(AdminUser u) async {
    if (u.email == user?.email) return; // can't remove yourself
    team = team.where((x) => x.email != u.email).toList();
    await _saveTeam();
  }

  Future<void> resetDemoData() async {
    await repo.resetToSamples();
    await refresh();
  }
}

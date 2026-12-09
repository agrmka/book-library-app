import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/book_repository.dart';
import '../l10n/strings.dart';
import '../models/book.dart';
import '../models/subject.dart';

/// Reader-side state: catalogue, settings, reading progress, bookmarks.
/// Progress and bookmarks are stored only on the reader's own phone.
class AppState extends ChangeNotifier {
  AppState(this.repo);
  final BookRepository repo;

  List<Book> _books = [];
  List<String> categories = [];
  SubjectTree tree = SubjectTree(const []);
  bool loading = true;
  String? loadError;

  bool hindiUi = false;

  /// False until the reader picks Hindi or English on first launch.
  bool languageChosen = true;
  ThemeMode themeMode = ThemeMode.system;

  /// bookId -> last page read (1-based)
  final Map<String, int> lastPage = {};

  /// bookId -> last opened time
  final Map<String, DateTime> lastOpened = {};
  final List<Bookmark> bookmarks = [];

  S get s => S(hindiUi);

  List<Book> get books => _books.where((b) => !b.hidden).toList();

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    hindiUi = p.getBool('ui.hindi') ?? false;
    languageChosen = p.containsKey('ui.hindi');
    themeMode = ThemeMode.values.byName(p.getString('ui.theme') ?? 'system');
    final prog = p.getString('reader.progress');
    if (prog != null) {
      final m = jsonDecode(prog) as Map<String, dynamic>;
      m.forEach((k, v) {
        lastPage[k] = v['page'] as int;
        lastOpened[k] = DateTime.parse(v['at'] as String);
      });
    }
    final bm = p.getString('reader.bookmarks');
    if (bm != null) {
      bookmarks
        ..clear()
        ..addAll((jsonDecode(bm) as List).map((e) => Bookmark.fromJson(e as Map<String, dynamic>)));
    }
    await refresh();
  }

  Future<void> refresh() async {
    try {
      _books = await repo.fetchBooks();
      final subjects = await repo.fetchSubjects();
      if (subjects == null) categories = await repo.fetchCategories();
      tree = subjects != null ? SubjectTree(subjects) : SubjectTree.fromCategories(categories);
      loadError = null;
    } catch (e) {
      loadError = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  /// Subjects with at least one live book, in admin order.
  List<Subject> visibleChildren(String? parentId) =>
      tree.childrenOf(parentId).where((x) => tree.booksFor(x, books).isNotEmpty).toList();

  List<Book> get otherBooks => tree.otherBooks(books);

  /// The subject shown for a book on its card: its first top-level subject.
  String subjectLabel(Book b) {
    final tops = tree.topLevelFor(b);
    return tops.isEmpty ? s.otherBooks : tops.first.name(hindiUi);
  }

  Book? bookById(String id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<String> get languages {
    final set = books.map((b) => b.language).toSet().toList()..sort();
    return set;
  }

  /// Authors sorted by English name, with book counts.
  Map<String, int> get authorCounts {
    final m = <String, int>{};
    for (final b in books) {
      m[b.authorEn] = (m[b.authorEn] ?? 0) + 1;
    }
    final keys = m.keys.toList()..sort();
    return {for (final k in keys) k: m[k]!};
  }

  String authorDisplay(String authorEn) {
    if (!hindiUi) return authorEn;
    final b = books.firstWhere((b) => b.authorEn == authorEn);
    return b.authorHi.isNotEmpty ? b.authorHi : authorEn;
  }

  List<Book> get recentlyAdded => (List.of(books)..sort((a, b) => b.addedAt.compareTo(a.addedAt))).take(10).toList();

  List<Book> get continueReading {
    final ids = lastOpened.keys.toList()..sort((a, b) => lastOpened[b]!.compareTo(lastOpened[a]!));
    return ids.map(bookById).whereType<Book>().where((b) => !b.hidden).toList();
  }

  Future<void> setHindi(bool v) async {
    hindiUi = v;
    languageChosen = true;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('ui.hindi', v);
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('ui.theme', m.name);
  }

  Future<void> recordProgress(String bookId, int page) async {
    lastPage[bookId] = page;
    lastOpened[bookId] = DateTime.now();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    p.setString(
      'reader.progress',
      jsonEncode({
        for (final k in lastPage.keys)
          k: {'page': lastPage[k], 'at': (lastOpened[k] ?? DateTime.now()).toIso8601String()},
      }),
    );
  }

  Future<void> removeFromHistory(String bookId) async {
    lastPage.remove(bookId);
    lastOpened.remove(bookId);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    p.setString(
      'reader.progress',
      jsonEncode({
        for (final k in lastPage.keys)
          k: {'page': lastPage[k], 'at': (lastOpened[k] ?? DateTime.now()).toIso8601String()},
      }),
    );
  }

  Future<void> _saveBookmarks() async {
    final p = await SharedPreferences.getInstance();
    p.setString('reader.bookmarks', jsonEncode(bookmarks.map((b) => b.toJson()).toList()));
  }

  bool isBookmarked(String bookId, int page) => bookmarks.any((b) => b.bookId == bookId && b.page == page);

  Future<void> toggleBookmark(String bookId, int page) async {
    if (isBookmarked(bookId, page)) {
      bookmarks.removeWhere((b) => b.bookId == bookId && b.page == page);
    } else {
      bookmarks.insert(0, Bookmark(bookId: bookId, page: page, createdAt: DateTime.now()));
    }
    notifyListeners();
    await _saveBookmarks();
  }

  Future<void> removeBookmark(Bookmark b) async {
    bookmarks.remove(b);
    notifyListeners();
    await _saveBookmarks();
  }
}

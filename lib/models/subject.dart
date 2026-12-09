import 'book.dart';

/// One subject in the admin-built subject tree, e.g. "Ayurveda" or its
/// branch "Classical texts". A subject collects every book that has any
/// of its [tags], plus all the books of its branches.
class Subject {
  final String id;

  /// null for a top-level subject.
  final String? parentId;
  final String nameEn;
  final String nameHi;
  final List<String> tags;
  final int sort;

  const Subject({
    required this.id,
    this.parentId,
    required this.nameEn,
    this.nameHi = '',
    this.tags = const [],
    this.sort = 0,
  });

  String name(bool hindiUi) => hindiUi && nameHi.isNotEmpty ? nameHi : nameEn;

  Subject copyWith({String? nameEn, String? nameHi, List<String>? tags, int? sort}) => Subject(
    id: id,
    parentId: parentId,
    nameEn: nameEn ?? this.nameEn,
    nameHi: nameHi ?? this.nameHi,
    tags: tags ?? this.tags,
    sort: sort ?? this.sort,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'parent_id': parentId,
    'name_en': nameEn,
    'name_hi': nameHi,
    'tags': tags,
    'sort': sort,
  };

  factory Subject.fromJson(Map<String, dynamic> j) => Subject(
    id: j['id'] as String,
    parentId: j['parent_id'] as String?,
    nameEn: (j['name_en'] ?? '') as String,
    nameHi: (j['name_hi'] ?? '') as String,
    tags: ((j['tags'] ?? const []) as List).map((e) => e.toString()).toList(),
    sort: (j['sort'] ?? 0) as int,
  );
}

/// Tags are compared without regard to case or extra spaces.
String tagKey(String t) => t.trim().toLowerCase();

/// The tags a book is matched on. In [legacy] mode (database not yet
/// updated, subjects made from the old categories) the book's single
/// category counts as a tag too.
Set<String> bookTagKeys(Book b, {bool legacy = false}) => {
  for (final t in b.tags) tagKey(t),
  if (legacy && b.category.isNotEmpty) tagKey(b.category),
};

/// The whole subject tree with helpers to find books and branches.
class SubjectTree {
  SubjectTree(List<Subject> all, {this.legacy = false}) : subjects = List.unmodifiable(all);

  /// Built from the old category list, because the database has no
  /// subjects table yet (supabase/004_subject_tree.sql not run).
  final bool legacy;

  /// A tree made from the old flat category list: one top-level subject
  /// per category, collecting books of that category.
  factory SubjectTree.fromCategories(List<String> categories) => SubjectTree([
    for (var i = 0; i < categories.length; i++)
      Subject(id: 'cat:${categories[i]}', nameEn: categories[i], tags: [categories[i]], sort: i + 1),
  ], legacy: true);

  /// Deepest level allowed: top level (1) > branch (2) > sub-branch (3).
  static const maxDepth = 3;

  final List<Subject> subjects;

  Subject? byId(String? id) {
    for (final s in subjects) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<Subject> childrenOf(String? parentId) {
    final c = subjects.where((s) => s.parentId == parentId).toList()
      ..sort((a, b) => a.sort != b.sort ? a.sort.compareTo(b.sort) : a.nameEn.compareTo(b.nameEn));
    return c;
  }

  List<Subject> get topLevel => childrenOf(null);

  /// 1 for a top-level subject.
  int depth(Subject s) {
    var d = 1;
    var p = byId(s.parentId);
    while (p != null && d < 10) {
      d++;
      p = byId(p.parentId);
    }
    return d;
  }

  /// The path from the top level down to [s], [s] included.
  List<Subject> pathTo(Subject s) {
    final path = <Subject>[s];
    var p = byId(s.parentId);
    while (p != null && path.length < 10) {
      path.insert(0, p);
      p = byId(p.parentId);
    }
    return path;
  }

  /// [s] and every branch under it.
  List<Subject> withDescendants(Subject s) {
    final out = <Subject>[s];
    for (final c in childrenOf(s.id)) {
      out.addAll(withDescendants(c));
    }
    return out;
  }

  Set<String> _keysUnder(Subject s) => {
    for (final x in withDescendants(s))
      for (final t in x.tags) tagKey(t),
  };

  bool _matches(Book b, Set<String> keys) => keys.isNotEmpty && bookTagKeys(b, legacy: legacy).any(keys.contains);

  /// Books that belong to [s] or to any of its branches.
  List<Book> booksFor(Subject s, Iterable<Book> books) {
    final keys = _keysUnder(s);
    return books.where((b) => _matches(b, keys)).toList();
  }

  /// Books that no subject collects: shown as "Other books".
  List<Book> otherBooks(Iterable<Book> books) {
    final keys = {
      for (final s in subjects)
        for (final t in s.tags) tagKey(t),
    };
    return books.where((b) => !_matches(b, keys)).toList();
  }

  /// The top-level subjects a book appears under.
  List<Subject> topLevelFor(Book b) => topLevel.where((s) => _matches(b, _keysUnder(s))).toList();
}

String _tagRoot(String t) {
  var x = t.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  // Common spelling drift in transliteration: Ayurveda / Ayurved, Stotras / Stotra.
  while (x.length > 4 && (x.endsWith('a') || x.endsWith('s'))) {
    x = x.substring(0, x.length - 1);
  }
  return x.replaceAll('aa', 'a').replaceAll('ee', 'i').replaceAll('oo', 'u').replaceAll('sh', 's');
}

int _distance(String a, String b) {
  if ((a.length - b.length).abs() > 1) return 2;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// True when two different tags are probably the same word spelt
/// differently, e.g. "Ayurveda" and "Ayurved", or "Upanishad" and "Upnishad".
bool similarTags(String a, String b) {
  if (tagKey(a) == tagKey(b)) return true;
  final x = _tagRoot(a), y = _tagRoot(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  return x.length >= 5 && y.length >= 5 && _distance(x, y) <= 1;
}

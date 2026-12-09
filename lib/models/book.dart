/// Where a book is in its life: Draft (being prepared), Live (readers see
/// it) or Hidden (taken out of the app for now).
enum BookStatus { live, draft, hidden }

/// One book in the library catalogue.
///
/// Titles and authors have an English (roman) field and a Devanagari field,
/// so search works whichever script the reader types in.
class Book {
  final String id;
  final String titleEn;
  final String titleHi;
  final String authorEn;
  final String authorHi;

  /// Language of the book's text, e.g. "Hindi", "Sanskrit", "English".
  final String language;

  /// One main category, e.g. "Ayurveda". (Tags hold everything else.)
  final String category;

  /// Free tags, English only, e.g. ["Upanishad", "Commentary"].
  final List<String> tags;
  final String description;

  /// Where the PDF lives. "asset:..." for bundled samples, otherwise an
  /// https URL (Cloudflare R2 in Phase 2).
  final String fileUrl;

  /// Optional cover image URL. Empty means the app draws a cover.
  final String coverUrl;
  final int pages;
  final int year;
  final bool hidden;

  /// True for a Draft (always hidden from readers too).
  final bool draft;
  final DateTime addedAt;

  /// Where the book came from, for credit and rights checks (from the
  /// catalogue spreadsheet). All may be empty.
  final String translator;
  final String source;
  final String sourceUrl;
  final String rights;

  /// "Low", "Low-Medium", "Medium", ... as judged in the catalogue.
  final String rightsRisk;

  /// The catalogue's ID (e.g. "GB0001"), so a book is never imported twice.
  final String catalogueId;

  const Book({
    required this.id,
    required this.titleEn,
    this.titleHi = '',
    required this.authorEn,
    this.authorHi = '',
    required this.language,
    required this.category,
    this.tags = const [],
    this.description = '',
    required this.fileUrl,
    this.coverUrl = '',
    this.pages = 0,
    this.year = 0,
    this.hidden = false,
    this.draft = false,
    required this.addedAt,
    this.translator = '',
    this.source = '',
    this.sourceUrl = '',
    this.rights = '',
    this.rightsRisk = '',
    this.catalogueId = '',
  });

  /// True when the catalogue rated the rights risk above "Low".
  bool get rightsToCheck => rightsRisk.isNotEmpty && rightsRisk.toLowerCase() != 'low';

  /// Main title: Devanagari when the book has one, otherwise English.
  /// (Agreed design: Devanagari first, with a small English line under it.)
  String displayTitle([bool hindiUi = false]) => titleHi.isNotEmpty ? titleHi : titleEn;

  /// The small second line under the title, or '' when there is none.
  String get secondaryTitle => titleHi.isNotEmpty && titleEn.isNotEmpty && titleEn != titleHi ? titleEn : '';

  /// Author in the same script as the main title where we have it.
  String displayAuthor([bool hindiUi = false]) =>
      (authorHi.isNotEmpty && (hindiUi || titleHi.isNotEmpty)) ? authorHi : authorEn;

  BookStatus get status => !hidden ? BookStatus.live : (draft ? BookStatus.draft : BookStatus.hidden);

  Book withStatus(BookStatus s) => copyWith(hidden: s != BookStatus.live, draft: s == BookStatus.draft);

  /// What still needs filling in before this book looks right in the app.
  List<String> get missing => [
    if (authorEn.trim().isEmpty || const {'na', 'n/a', 'unknown', '-'}.contains(authorEn.trim().toLowerCase()))
      'Author',
    if (titleHi.isEmpty && language != 'English') 'Devanagari title',
    if (RegExp(r'_|\.pdf$|^(scan|img|dsc|document)\b', caseSensitive: false).hasMatch(titleEn)) 'Title check',
  ];

  Book copyWith({
    String? titleEn,
    String? titleHi,
    String? authorEn,
    String? authorHi,
    String? language,
    String? category,
    List<String>? tags,
    String? description,
    String? fileUrl,
    String? coverUrl,
    int? pages,
    int? year,
    bool? hidden,
    bool? draft,
    String? translator,
    String? source,
    String? sourceUrl,
    String? rights,
    String? rightsRisk,
  }) => Book(
    id: id,
    titleEn: titleEn ?? this.titleEn,
    titleHi: titleHi ?? this.titleHi,
    authorEn: authorEn ?? this.authorEn,
    authorHi: authorHi ?? this.authorHi,
    language: language ?? this.language,
    category: category ?? this.category,
    tags: tags ?? this.tags,
    description: description ?? this.description,
    fileUrl: fileUrl ?? this.fileUrl,
    coverUrl: coverUrl ?? this.coverUrl,
    pages: pages ?? this.pages,
    year: year ?? this.year,
    hidden: hidden ?? this.hidden,
    draft: draft ?? this.draft,
    addedAt: addedAt,
    translator: translator ?? this.translator,
    source: source ?? this.source,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    rights: rights ?? this.rights,
    rightsRisk: rightsRisk ?? this.rightsRisk,
    catalogueId: catalogueId,
  );

  /// Database columns added by supabase/006_book_sources.sql.
  static const sourceColumns = ['translator', 'source', 'source_url', 'rights', 'rights_risk', 'catalogue_id'];

  Map<String, dynamic> toJson() => {
    'id': id,
    'title_en': titleEn,
    'title_hi': titleHi,
    'author_en': authorEn,
    'author_hi': authorHi,
    'language': language,
    'category': category,
    'tags': tags,
    'description': description,
    'file_url': fileUrl,
    'cover_url': coverUrl,
    'pages': pages,
    'year': year,
    'hidden': hidden,
    'status': status.name,
    'added_at': addedAt.toIso8601String(),
    'translator': translator,
    'source': source,
    'source_url': sourceUrl,
    'rights': rights,
    'rights_risk': rightsRisk,
    'catalogue_id': catalogueId,
  };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
    id: j['id'] as String,
    titleEn: (j['title_en'] ?? '') as String,
    titleHi: (j['title_hi'] ?? '') as String,
    authorEn: (j['author_en'] ?? '') as String,
    authorHi: (j['author_hi'] ?? '') as String,
    language: (j['language'] ?? 'Hindi') as String,
    category: (j['category'] ?? 'Other') as String,
    tags: ((j['tags'] ?? const []) as List).map((e) => e.toString()).toList(),
    description: (j['description'] ?? '') as String,
    fileUrl: (j['file_url'] ?? '') as String,
    coverUrl: (j['cover_url'] ?? '') as String,
    pages: (j['pages'] ?? 0) as int,
    year: (j['year'] ?? 0) as int,
    hidden: (j['hidden'] ?? false) as bool,
    draft: j['status'] == 'draft',
    translator: (j['translator'] ?? '') as String,
    source: (j['source'] ?? '') as String,
    sourceUrl: (j['source_url'] ?? '') as String,
    rights: (j['rights'] ?? '') as String,
    rightsRisk: (j['rights_risk'] ?? '') as String,
    catalogueId: (j['catalogue_id'] ?? '') as String,
    addedAt: DateTime.tryParse((j['added_at'] ?? '') as String) ?? DateTime(2026),
  );
}

/// A saved place in a book.
class Bookmark {
  final String bookId;
  final int page;
  final String note;
  final DateTime createdAt;
  const Bookmark({required this.bookId, required this.page, this.note = '', required this.createdAt});

  Map<String, dynamic> toJson() => {
    'book_id': bookId,
    'page': page,
    'note': note,
    'created_at': createdAt.toIso8601String(),
  };
  factory Bookmark.fromJson(Map<String, dynamic> j) => Bookmark(
    bookId: j['book_id'] as String,
    page: j['page'] as int,
    note: (j['note'] ?? '') as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

/// Admin roles. Super-admin can do everything, editors add/edit/remove books.
enum AdminRole { superAdmin, editor }

class AdminUser {
  final String id;
  final String email;
  final String name;
  final AdminRole role;
  const AdminUser({this.id = '', required this.email, required this.name, required this.role});

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name, 'role': role.name};
  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
    id: (j['id'] ?? '') as String,
    email: j['email'] as String,
    name: j['name'] as String,
    role: AdminRole.values.byName(j['role'] as String),
  );

  /// A row of the admin_members table in Supabase.
  factory AdminUser.fromRow(Map<String, dynamic> r) => AdminUser(
    id: r['user_id'] as String,
    email: r['email'] as String,
    name: (r['name'] ?? '') as String,
    role: r['role'] == 'super_admin' ? AdminRole.superAdmin : AdminRole.editor,
  );
}

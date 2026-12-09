import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// One row of the book catalogue spreadsheet
/// ("Granthalaya Books - catalogue.xlsx").
class CatalogueRow {
  const CatalogueRow(this.cells);
  final Map<String, String> cells;

  String _get(String column) => (cells[column] ?? '').trim();

  String get id => _get('ID');
  String get folder => _get('Folder');
  String get fileName => _get('File name');
  String get titleHi => _get('Title (Devanagari)');
  String get titleEn => _get('Title (English)');
  String get author => _get('Author');
  String get translator => _get('Translator / editor');
  String get language => _get('Language');
  String get category => _get('Category');
  List<String> get rawTags => [
    for (final t in _get('Tags').split(RegExp(r'[;,]')))
      if (t.trim().isNotEmpty) t.trim(),
  ];
  int get pages => int.tryParse(_get('Pages').split('.').first) ?? 0;
  String get source => _get('Source');
  String get sourceUrl => _get('Source URL');
  String get rightsBasis => _get('Rights basis');
  String get rightsRisk => _get('Rights risk');
  String get notes => _get('Notes');

  /// Tags for the book, mapped onto the subject tree's tags.
  List<String> get tags => mapCatalogueTags(category, rawTags, language, title: titleEn);
}

/// Read the first sheet of an .xlsx file. The first row holds the column
/// names. Empty rows are skipped.
List<CatalogueRow> readCatalogueXlsx(Uint8List bytes) {
  final zip = ZipDecoder().decodeBytes(bytes);
  String? text(String name) {
    final f = zip.findFile(name);
    return f == null ? null : utf8.decode(f.content as List<int>);
  }

  final shared = <String>[];
  final ss = text('xl/sharedStrings.xml');
  if (ss != null) {
    for (final si in XmlDocument.parse(ss).findAllElements('si')) {
      shared.add(si.findAllElements('t').map((t) => t.innerText).join());
    }
  }

  // The first sheet listed in the workbook.
  var sheetPath = 'xl/worksheets/sheet1.xml';
  final wb = text('xl/workbook.xml');
  final rels = text('xl/_rels/workbook.xml.rels');
  if (wb != null && rels != null) {
    final first = XmlDocument.parse(wb).findAllElements('sheet').firstOrNull;
    final rid = first?.getAttribute('r:id');
    for (final r in XmlDocument.parse(rels).findAllElements('Relationship')) {
      if (r.getAttribute('Id') == rid) {
        final t = r.getAttribute('Target') ?? '';
        sheetPath = t.startsWith('/') ? t.substring(1) : 'xl/$t';
      }
    }
  }
  final sheet = text(sheetPath);
  if (sheet == null) throw const FormatException('No sheet found in this file');

  int colIndex(String ref) {
    var n = 0;
    for (final c in ref.codeUnits) {
      if (c < 65 || c > 90) break;
      n = n * 26 + (c - 64);
    }
    return n - 1;
  }

  final table = <List<String>>[];
  for (final row in XmlDocument.parse(sheet).findAllElements('row')) {
    final cells = <int, String>{};
    for (final c in row.findElements('c')) {
      final idx = colIndex(c.getAttribute('r') ?? 'A');
      final type = c.getAttribute('t');
      String v;
      if (type == 'inlineStr') {
        v = c.findAllElements('t').map((t) => t.innerText).join();
      } else {
        final raw = c.getElement('v')?.innerText ?? '';
        v = type == 's' ? (shared.elementAtOrNull(int.tryParse(raw) ?? -1) ?? '') : raw;
      }
      cells[idx] = v;
    }
    if (cells.isEmpty) continue;
    final width = cells.keys.reduce((a, b) => a > b ? a : b) + 1;
    table.add([for (var i = 0; i < width; i++) cells[i] ?? '']);
  }
  if (table.isEmpty) return [];
  final header = table.first.map((h) => h.trim()).toList();
  return [
    for (final r in table.skip(1))
      if (r.any((x) => x.trim().isNotEmpty))
        CatalogueRow({for (var i = 0; i < header.length; i++) header[i]: i < r.length ? r[i] : ''}),
  ];
}

/// Spreadsheet words that mean a subject-tree tag. Keys are lower case.
const _synonyms = {
  // Category column values
  'gita': 'Bhagavad Gita',
  'ramayan': 'Ramayana',
  'mahabharat': 'Mahabharata',
  'upanishads': 'Upanishad',
  'vedas': 'Veda',
  'puranas': 'Purana',
  // Tag values
  'bhagavata': 'Bhagavata Purana',
  'samkhya': 'Sankhya',
  'vaisheshika': 'Nyaya',
  'brahma sutra': 'Vedanta',
  'dharmasutra': 'Dharmashastra',
  'grihya sutra': 'Dharmashastra',
  'sant': 'Sant',
  'doha': 'Sant',
  'ram tirth': 'Modern Teacher',
  'aurobindo': 'Modern Teacher',
  'gandhi': 'Modern Teacher',
  'dayanand': 'Modern Teacher',
  'vivekananda': 'Vivekananda',
  'surgery': 'Classical',
  'yoga vasishtha': 'Vedanta',
  'jnana yoga': 'Yoga',
  'karma yoga': 'Yoga',
  'kriya yoga': 'Yoga',
  'stotra': 'Stotra',
  'bhajan': 'Bhakti',
  'devotional poetry': 'Bhakti',
};

/// Words that only describe the language: the book's language field
/// already says this.
const _languageWords = {'hindi', 'sanskrit', 'english', 'awadhi'};

String _titleCase(String t) => t.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');

/// Turn the spreadsheet's Category and Tags into the book's tags, so the
/// subject tree places it automatically. The original words are kept
/// (title-cased) and the matching tree tags are added.
List<String> mapCatalogueTags(String category, List<String> rawTags, String language, {String title = ''}) {
  final out = <String>[];
  void add(String t) {
    if (t.isEmpty || out.any((x) => x.toLowerCase() == t.toLowerCase())) return;
    out.add(t);
  }

  final words = [if (category.isNotEmpty) category, ...rawTags].map((w) => w.toLowerCase().trim());
  for (final w in words) {
    if (w.isEmpty || _languageWords.contains(w)) continue;
    add(_synonyms[w] ?? _titleCase(w));
  }
  final has = out.map((t) => t.toLowerCase()).toSet();
  // Gita: text or commentary branch.
  if (has.contains('bhagavad gita')) {
    if (has.contains('commentary')) add('Gita Commentary');
    if (has.contains('translation') || language.toLowerCase() != 'sanskrit') add('Gita Translation');
  }
  // Ramcharitmanas sits under Ramayana; Tulsidas books under Sant Sahitya.
  if (has.contains('ramcharitmanas')) add('Ramayana');
  // Branches the spreadsheet does not name, recognised from the title.
  final t = title.toLowerCase();
  bool named(List<String> words) => words.any((w) => RegExp('\\b$w').hasMatch(t));
  if (has.contains('upanishad')) {
    if (named(_principalUpanishads)) {
      add('Principal Upanishad');
    } else if (t.contains('upanishad')) {
      add('Minor Upanishad');
    }
  }
  if (has.contains('purana')) {
    if (t.contains('bhagavat') && !t.contains('devi')) {
      add('Bhagavata Purana');
    } else if (t.contains('devi') || named(_upapuranas)) {
      add('Upapurana');
    } else if (named(_mahapuranas)) {
      add('Mahapurana');
    }
  }
  if (has.contains('ayurveda') && named(['charaka', 'sushruta', 'ashtanga'])) add('Brihat Trayi');
  if (has.contains('ayurveda') && named(['madhava nidana', 'sharngadhara', 'bhavaprakasha'])) add('Laghu Trayi');
  return out;
}

const _principalUpanishads = [
  'isha',
  'kena',
  'katha',
  'prashna',
  'mundaka',
  'mandukya',
  'taittiriya',
  'aitareya',
  'chandogya',
  'brihadaranyaka',
  'shvetashvatara',
  'upanishads part',
  'the upanishads',
];
const _mahapuranas = [
  'agni',
  'brahmanda',
  'brahma purana',
  'brahmavaivarta',
  'brahma vaivarta',
  'garuda',
  'kurma',
  'linga',
  'markandeya',
  'matsya',
  'narada',
  'vishnu',
  'vayu',
  'padma',
  'shiva',
  'skanda',
  'vamana',
  'varaha',
  'bhavishya',
];
const _upapuranas = ['kalika', 'narasimha', 'samba', 'mudgala', 'ganesha'];

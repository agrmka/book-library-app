import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:book_library/admin/catalogue_import.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tiny .xlsx with shared strings, like Excel writes.
Uint8List _xlsx(List<List<String>> rows) {
  final strings = <String>[];
  int idx(String s) {
    final i = strings.indexOf(s);
    if (i >= 0) return i;
    strings.add(s);
    return strings.length - 1;
  }

  final sheetRows = StringBuffer();
  for (var r = 0; r < rows.length; r++) {
    sheetRows.write('<row r="${r + 1}">');
    for (var c = 0; c < rows[r].length; c++) {
      if (rows[r][c].isEmpty) continue;
      final ref = '${String.fromCharCode(65 + c)}${r + 1}';
      sheetRows.write('<c r="$ref" t="s"><v>${idx(rows[r][c])}</v></c>');
    }
    sheetRows.write('</row>');
  }
  final a = Archive()
    ..addFile(
      ArchiveFile.string(
        'xl/worksheets/sheet1.xml',
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>$sheetRows</sheetData></worksheet>',
      ),
    )
    ..addFile(
      ArchiveFile.string(
        'xl/sharedStrings.xml',
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">${strings.map((s) => '<si><t>$s</t></si>').join()}</sst>',
      ),
    );
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  test('reads the catalogue spreadsheet by column name', () {
    final rows = readCatalogueXlsx(
      _xlsx([
        [
          'ID',
          'File name',
          'Title (Devanagari)',
          'Title (English)',
          'Author',
          'Language',
          'Category',
          'Tags',
          'Rights risk',
        ],
        [
          'GB0001',
          'Gita.pdf',
          'श्रीमद्भगवद्गीता',
          'Bhagavad Gita',
          'Ved Vyasa',
          'Sanskrit',
          'Gita',
          'gita; vedanta',
          'Low',
        ],
        ['GB0002', 'Isha.pdf', '', 'Isha Upanishad', '', 'Hindi', 'Upanishad', 'upanishad; hindi', 'Medium'],
      ]),
    );
    expect(rows.length, 2);
    expect(rows.first.id, 'GB0001');
    expect(rows.first.titleHi, 'श्रीमद्भगवद्गीता');
    expect(rows.first.tags, ['Bhagavad Gita', 'Vedanta']);
    expect(rows[1].author, '');
    expect(rows[1].rightsRisk, 'Medium');
    // "hindi" only repeats the language, so it is not kept as a tag.
    expect(rows[1].tags, ['Upanishad', 'Principal Upanishad']);
  });

  test('spreadsheet words are mapped onto the subject tree', () {
    expect(
      mapCatalogueTags('Gita', ['gita', 'commentary'], 'Hindi'),
      containsAll(['Bhagavad Gita', 'Gita Commentary']),
    );
    expect(mapCatalogueTags('Darshana', ['samkhya'], 'Sanskrit'), contains('Sankhya'));
    expect(mapCatalogueTags('Purana', ['purana'], 'Sanskrit', title: 'Garuda Purana'), contains('Mahapurana'));
    expect(
      mapCatalogueTags('Upanishad', ['upanishad'], 'Sanskrit', title: 'Kaushitaki Upanishad'),
      contains('Minor Upanishad'),
    );
    expect(mapCatalogueTags('Vedanta', ['ram tirth'], 'Hindi'), contains('Modern Teacher'));
  });
}

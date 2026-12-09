import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/sample_books.dart';
import '../models/book.dart';
import '../widgets/theme.dart';
import 'admin_state.dart';
import 'books_page.dart';
import 'catalogue_import.dart';
import 'pdf_tools.dart';

enum _State { ready, noFile, inLibrary, working, done, failed }

class _Item {
  _Item(this.row);
  final CatalogueRow row;
  PlatformFile? file;
  _State state = _State.noFile;
  String message = '';
}

/// Bulk upload from the catalogue spreadsheet: pick the spreadsheet, pick
/// the PDFs, and every matching book is uploaded as a Draft with its
/// title, author, language, tags (placed in the subject tree), pages and
/// cover filled in. Then review the drafts and make them Live.
class BulkUploadPage extends StatefulWidget {
  const BulkUploadPage({super.key});
  @override
  State<BulkUploadPage> createState() => _BulkUploadPageState();
}

class _BulkUploadPageState extends State<BulkUploadPage> {
  String? _sheetName;
  String? _error;
  List<_Item> _items = [];
  final List<PlatformFile> _extraFiles = [];
  bool _running = false;
  bool _stop = false;
  int _doneThisRun = 0;

  AdminState get _admin => context.read<AdminState>();

  /// Is this catalogue row already in the library?
  bool _inLibrary(CatalogueRow r) => _admin.books.any(
    (b) =>
        (b.catalogueId.isNotEmpty && b.catalogueId == r.id) ||
        (b.catalogueId.isEmpty && b.titleEn.toLowerCase() == r.titleEn.toLowerCase() && b.language == r.language),
  );

  void _refreshStates() {
    for (final it in _items) {
      if (it.state == _State.done || it.state == _State.failed || it.state == _State.working) continue;
      it.state = _inLibrary(it.row)
          ? _State.inLibrary
          : it.file == null
          ? _State.noFile
          : _State.ready;
    }
  }

  Future<void> _pickSheet() async {
    setState(() => _error = null);
    try {
      final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['xlsx']);
      if (f == null) return;
      final rows = readCatalogueXlsx(await f.readAsBytes());
      if (rows.isEmpty || rows.first.fileName.isEmpty && rows.first.titleEn.isEmpty) {
        setState(() => _error = 'This spreadsheet has no "File name" or "Title (English)" column.');
        return;
      }
      final files = [..._extraFiles, for (final it in _items) ?it.file];
      setState(() {
        _sheetName = '${f.name}  (${rows.length} books)';
        _items = [for (final r in rows) _Item(r)];
        _extraFiles.clear();
        _matchFiles(files);
      });
    } catch (e) {
      setState(() => _error = 'Could not read the spreadsheet: $e');
    }
  }

  void _matchFiles(List<PlatformFile> files) {
    String key(String n) => n.trim().toLowerCase();
    final byName = {for (final it in _items) key(it.row.fileName): it};
    for (final f in files) {
      final it = byName[key(f.name)];
      if (it != null) {
        it.file = f;
      } else if (!_extraFiles.any((x) => key(x.name) == key(f.name))) {
        _extraFiles.add(f);
      }
    }
    _refreshStates();
  }

  Future<void> _pickPdfs() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (files.isEmpty) return;
    setState(() => _matchFiles(files));
  }

  static String _cleanAuthor(String a) =>
      a.replaceAll(RegExp(r'\s*\((?:c\.\s*)?\d{3,4}[^)]*\)'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

  Future<void> _upload(_Item it) async {
    final admin = _admin;
    final r = it.row;
    setState(() {
      it.state = _State.working;
      it.message = 'Reading PDF…';
    });
    try {
      final bytes = await it.file!.readAsBytes();
      final info = await readPdf(bytes, it.file!.name, maxThumbs: 4);
      var fileUrl = sampleFile;
      var coverUrl = info.coverPng == null ? '' : 'data:image/png;base64,${base64Encode(info.coverPng!)}';
      if (admin.online) {
        fileUrl = await admin.uploadFile('book', bytes, onStatus: (m) => setState(() => it.message = m));
        if (info.coverPng != null) {
          coverUrl = await admin.uploadFile('cover', info.coverPng!, onStatus: (m) => setState(() => it.message = m));
        }
      }
      setState(() => it.message = 'Saving…');
      final book = Book(
        id: admin.newBookId(),
        titleEn: r.titleEn.isNotEmpty ? r.titleEn : r.titleHi,
        titleHi: r.titleHi,
        authorEn: _cleanAuthor(r.author),
        authorHi: admin.authorHiFor(_cleanAuthor(r.author)) ?? '',
        language: r.language.isEmpty ? 'Hindi' : r.language,
        category: '',
        tags: r.tags,
        description: r.notes,
        fileUrl: fileUrl,
        coverUrl: coverUrl,
        pages: info.pages > 0 ? info.pages : r.pages,
        hidden: true,
        draft: true,
        addedAt: DateTime.now(),
        translator: r.translator,
        source: r.source,
        sourceUrl: r.sourceUrl,
        rights: r.rightsBasis,
        rightsRisk: r.rightsRisk,
        catalogueId: r.id,
      );
      await admin.saveImported(book);
      setState(() {
        it.state = _State.done;
        it.message = 'Saved as draft';
        _doneThisRun++;
      });
    } catch (e) {
      setState(() {
        it.state = _State.failed;
        it.message = '$e';
      });
    }
  }

  Future<void> _start() async {
    setState(() {
      _running = true;
      _stop = false;
      _doneThisRun = 0;
    });
    for (final it in _items.where((i) => i.state == _State.ready || i.state == _State.failed && i.file != null)) {
      if (_stop || !mounted) break;
      await _upload(it);
    }
    await _admin.refresh();
    if (mounted) setState(() => _running = false);
  }

  void _review() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BooksPage(draftsOnly: true)));

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final ready = _items.where((i) => i.state == _State.ready || i.state == _State.failed && i.file != null).length;
    final counts = {for (final s in _State.values) s: _items.where((i) => i.state == s).length};
    final drafts = admin.books.where((b) => b.status == BookStatus.draft).length;
    final t = Theme.of(context).textTheme;

    Widget step(int n, String title, String help, Widget action, {bool done = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: done ? const Color(0xFF2E7D32) : saffron,
            child: done
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : Text(
                    '$n',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(help, style: t.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          action,
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulk upload', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (drafts > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.fact_check_outlined),
                label: Text('Review $drafts draft${drafts == 1 ? '' : 's'}'),
                onPressed: _review,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  step(
                    1,
                    _sheetName ?? 'Choose the catalogue spreadsheet',
                    'The .xlsx with one row per book: File name, titles, Author, Language, Category, Tags, Source, Rights.',
                    OutlinedButton.icon(
                      icon: const Icon(Icons.table_chart_outlined),
                      label: Text(_sheetName == null ? 'Choose spreadsheet' : 'Change'),
                      onPressed: _running ? null : _pickSheet,
                    ),
                    done: _sheetName != null,
                  ),
                  step(
                    2,
                    _items.isEmpty
                        ? 'Choose the PDFs'
                        : '${_items.where((i) => i.file != null).length} PDFs matched to the spreadsheet'
                              '${_extraFiles.isEmpty ? '' : ' · ${_extraFiles.length} not in it (skipped)'}',
                    'Pick as many as you like; you can add more in several goes. Tip: in the Windows file window, '
                    'open the main books folder, type *.pdf in its search box, then press Ctrl+A to pick the PDFs '
                    'of every subfolder at once. Only the PDFs you pick are uploaded.',
                    OutlinedButton.icon(
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Add PDFs'),
                      onPressed: _running || _items.isEmpty ? null : _pickPdfs,
                    ),
                    done: _items.any((i) => i.file != null),
                  ),
                  step(
                    3,
                    _running
                        ? 'Uploading… $_doneThisRun of ${_doneThisRun + ready} done'
                        : 'Upload $ready book${ready == 1 ? '' : 's'} as drafts',
                    'Each book gets its title, author, language, tags and subjects from the spreadsheet, '
                    'its page count and a cover from the PDF. Readers see nothing until you make it Live. '
                    'Keep this tab open while it runs.',
                    _running
                        ? OutlinedButton.icon(
                            icon: const Icon(Icons.stop),
                            label: const Text('Stop after this book'),
                            onPressed: () => setState(() => _stop = true),
                          )
                        : FilledButton.icon(
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: const Text('Upload'),
                            onPressed: ready == 0 ? null : _start,
                          ),
                  ),
                  step(
                    4,
                    'Review and make Live',
                    'Check the drafts (titles, covers, subjects, rights), fix anything, tick the good ones and '
                        'choose Make Live.',
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Review drafts'),
                      onPressed: drafts == 0 ? null : _review,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _count('Ready', counts[_State.ready]!, saffron),
                _count('Uploaded', counts[_State.done]!, const Color(0xFF2E7D32)),
                _count('Already in library', counts[_State.inLibrary]!, muted),
                _count('PDF not picked', counts[_State.noFile]!, muted),
                if (counts[_State.failed]! > 0) _count('Failed', counts[_State.failed]!, const Color(0xFF9A1B12)),
              ],
            ),
            const SizedBox(height: 8),
            for (final it in _items.where((i) => i.state != _State.noFile && i.state != _State.inLibrary))
              _row(admin, it),
            if (_items.every((i) => i.state == _State.noFile || i.state == _State.inLibrary))
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Add PDFs to see the books that will be uploaded.'),
              ),
          ],
        ],
      ),
    );
  }

  Widget _count(String label, int n, Color c) => Chip(
    label: Text(
      '$label · $n',
      style: TextStyle(color: c, fontWeight: FontWeight.w600),
    ),
    visualDensity: VisualDensity.compact,
  );

  Widget _row(AdminState admin, _Item it) {
    final r = it.row;
    final probe = Book(
      id: '',
      titleEn: r.titleEn,
      authorEn: '',
      language: r.language,
      category: '',
      tags: r.tags,
      fileUrl: '',
      addedAt: DateTime(2026),
    );
    final subjects = admin.tree.topLevelFor(probe).map((s) => s.nameEn).join(', ');
    final (icon, color) = switch (it.state) {
      _State.ready => (Icons.schedule, muted),
      _State.working => (Icons.cloud_upload_outlined, saffron),
      _State.done => (Icons.check_circle, const Color(0xFF2E7D32)),
      _State.failed => (Icons.error_outline, const Color(0xFF9A1B12)),
      _ => (Icons.remove, muted),
    };
    final risky = r.rightsRisk.isNotEmpty && r.rightsRisk.toLowerCase() != 'low';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(r.id, style: const TextStyle(fontSize: 13, color: muted)),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (r.titleHi.isNotEmpty) Text(r.titleHi, style: titleStyle(16)),
                Text(r.titleEn, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          Expanded(flex: 2, child: Text(r.language, style: const TextStyle(fontSize: 13))),
          Expanded(
            flex: 3,
            child: Text(
              subjects.isEmpty ? 'No subject matched' : subjects,
              style: TextStyle(fontSize: 13, color: subjects.isEmpty ? const Color(0xFF9A1B12) : null),
            ),
          ),
          SizedBox(
            width: 110,
            child: risky
                ? Text('Rights: ${r.rightsRisk}', style: const TextStyle(fontSize: 12, color: Color(0xFF9A1B12)))
                : const SizedBox.shrink(),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                if (it.state == _State.working)
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                else
                  Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    it.message.isEmpty ? (it.state == _State.ready ? 'Ready' : '') : it.message,
                    style: TextStyle(fontSize: 13, color: color),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

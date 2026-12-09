import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';

import '../data/sample_books.dart';
import '../models/book.dart';
import '../widgets/book_widgets.dart';
import 'admin_state.dart';

/// Add or edit one book.
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book});
  final Book? book;
  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _titleEn = TextEditingController(text: widget.book?.titleEn);
  late final _titleHi = TextEditingController(text: widget.book?.titleHi);
  late final _authorEn = TextEditingController(text: widget.book?.authorEn);
  late final _authorHi = TextEditingController(text: widget.book?.authorHi);
  late final _desc = TextEditingController(text: widget.book?.description);
  late final _year = TextEditingController(text: (widget.book?.year ?? 0) > 0 ? '${widget.book!.year}' : '');
  late final _fileUrl = TextEditingController(
    text: widget.book == null || widget.book!.fileUrl == sampleFile ? '' : widget.book!.fileUrl,
  );
  final _tagInput = TextEditingController();
  late String _language = widget.book?.language ?? 'Hindi';
  late String? _category = widget.book?.category ??
      (context.read<AdminState>().categories.contains('Others') ? 'Others' : null);
  late List<String> _tags = List.of(widget.book?.tags ?? const []);
  late String _coverUrl = widget.book?.coverUrl ?? '';
  late int _pages = widget.book?.pages ?? 0;
  late bool _hidden = widget.book?.hidden ?? false;
  String? _pickedName;
  Uint8List? _pickedBytes;
  Uint8List? _coverPng;
  String? _status;
  String? _pickError;
  bool _reading = false;

  Book _preview() => Book(
    id: widget.book?.id ?? 'preview',
    titleEn: _titleEn.text.isEmpty ? 'Title' : _titleEn.text,
    titleHi: _titleHi.text,
    authorEn: _authorEn.text.isEmpty ? 'Author' : _authorEn.text,
    authorHi: _authorHi.text,
    language: _language,
    category: _category ?? 'Other',
    tags: _tags,
    description: _desc.text,
    fileUrl: _fileUrl.text.trim().isEmpty ? sampleFile : _fileUrl.text.trim(),
    coverUrl: _coverUrl,
    pages: _pages,
    year: int.tryParse(_year.text) ?? 0,
    hidden: _hidden,
    addedAt: widget.book?.addedAt ?? DateTime.now(),
  );

  /// Pick a PDF: we count its pages and make a cover thumbnail from page 1.
  /// (Phase 2: the file itself is uploaded to online storage here.)
  Future<void> _pickPdf() async {
    setState(() {
      _pickError = null;
      _reading = true;
    });
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
      if (files.isEmpty) return;
      final f = files.first;
      final bytes = await f.readAsBytes();
      await pdfrxFlutterInitialize();
      final doc = await PdfDocument.openData(bytes, sourceName: f.name);
      try {
        final page = doc.pages.first;
        const w = 300;
        final h = (w * page.height / page.width).round();
        final img = await page.render(
          fullWidth: w.toDouble(),
          fullHeight: h.toDouble(),
          width: w,
          height: h,
          backgroundColor: 0xffffffff,
        );
        if (img != null) {
          final uiImage = await img.createImage();
          final png = await uiImage.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          uiImage.dispose();
          if (png != null) {
            _coverPng = png.buffer.asUint8List();
            _coverUrl = 'data:image/png;base64,${base64Encode(_coverPng!)}';
          }
        }
        _pages = doc.pages.length;
        _pickedBytes = bytes;
        _pickedName = '${f.name}  (${(bytes.length / 1048576).toStringAsFixed(1)} MB, ${doc.pages.length} pages)';
        if (_titleEn.text.isEmpty) _titleEn.text = f.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
      } finally {
        await doc.dispose();
      }
    } catch (e) {
      _pickError = 'Could not read this PDF: $e';
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  void _addTag(String t) {
    t = t.trim();
    if (t.isEmpty || _tags.contains(t)) return;
    setState(() {
      _tags = [..._tags, t];
      _tagInput.clear();
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final admin = context.read<AdminState>();
    if (admin.online && _pickedBytes == null && _fileUrl.text.trim().isEmpty) {
      setState(() => _pickError = 'Choose the book PDF first.');
      return;
    }
    try {
      if (admin.online && _pickedBytes != null) {
        _fileUrl.text = await admin.uploadFile('book', _pickedBytes!, onStatus: (m) => setState(() => _status = m));
        _pickedBytes = null;
      }
      if (admin.online && _coverPng != null) {
        _coverUrl = await admin.uploadFile('cover', _coverPng!, onStatus: (m) => setState(() => _status = m));
        _coverPng = null;
      }
      setState(() => _status = 'Saving…');
      final b = _preview();
      await admin.saveBook(widget.book == null ? Book.fromJson({...b.toJson(), 'id': admin.newBookId()}) : b);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _status = null;
        _pickError = 'Could not save: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final isNew = widget.book == null;
    InputDecoration dec(String label, {String? hint, String? helper}) =>
        InputDecoration(labelText: label, hintText: hint, helperText: helper, border: const OutlineInputBorder());
    String? req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

    final fields = Form(
      key: _form,
      onChanged: () => setState(() {}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Book file', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _reading ? null : _pickPdf,
                icon: _reading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.upload_file),
                label: const Text('Choose PDF'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _pickedName ?? 'Makes the cover and counts pages automatically.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (_pickError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_pickError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fileUrl,
            decoration: dec(
              'File link',
              hint: 'https://…/book.pdf',
              helper: admin.online
                  ? 'Filled in automatically when you save after choosing a PDF.'
                  : 'Sample mode: leave empty to use the sample PDF.',
            ),
          ),
          const SizedBox(height: 20),
          Text('Details', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _titleEn,
                  decoration: dec('Title (English letters) *', hint: 'Charaka Samhita'),
                  validator: req,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _titleHi,
                  decoration: dec('Title (देवनागरी)', hint: 'चरक संहिता'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Autocomplete<String>(
                  initialValue: TextEditingValue(text: _authorEn.text),
                  optionsBuilder: (v) => admin.allAuthors.where((a) => a.toLowerCase().contains(v.text.toLowerCase())),
                  onSelected: (a) {
                    _authorEn.text = a;
                    final hi = admin.authorHiFor(a);
                    if (hi != null && _authorHi.text.isEmpty) _authorHi.text = hi;
                    setState(() {});
                  },
                  fieldViewBuilder: (ctx, ctrl, focus, submit) {
                    return TextFormField(
                      controller: ctrl,
                      focusNode: focus,
                      decoration: dec('Author (English letters) *'),
                      validator: req,
                      onChanged: (v) => _authorEn.text = v,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(controller: _authorHi, decoration: dec('Author (देवनागरी)')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _language,
                  decoration: dec('Language *'),
                  items: [
                    for (final l in {...defaultLanguages, _language}) DropdownMenuItem(value: l, child: Text(l)),
                  ],
                  onChanged: (v) => setState(() => _language = v!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: admin.categories.contains(_category) ? _category : null,
                  decoration: dec('Main category *'),
                  items: [for (final c in admin.categories) DropdownMenuItem(value: c, child: Text(c))],
                  validator: (v) => v == null ? 'Required' : null,
                  onChanged: (v) => setState(() => _category = v),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 110,
                child: TextFormField(controller: _year, decoration: dec('Year'), keyboardType: TextInputType.number),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Tags (English)', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final t in _tags)
                InputChip(label: Text(t), onDeleted: () => setState(() => _tags = _tags.where((x) => x != t).toList())),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tagInput,
                  decoration: dec('Add a tag', hint: 'e.g. Commentary'),
                  onSubmitted: _addTag,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: () => _addTag(_tagInput.text), icon: const Icon(Icons.add)),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final t in admin.allTags.where((t) => !_tags.contains(t)).take(20))
                ActionChip(
                  label: Text(t, style: const TextStyle(fontSize: 12)),
                  onPressed: () => _addTag(t),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(controller: _desc, decoration: dec('Short description'), maxLines: 3),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hidden from readers'),
            subtitle: const Text('Keep it in the library but don’t show it in the app yet.'),
            value: _hidden,
            onChanged: (v) => setState(() => _hidden = v),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Add book' : 'Edit book'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _status != null
                ? Row(
                    children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 10),
                      Text(_status!),
                    ],
                  )
                : FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Save')),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth > 900;
          final preview = Column(
            children: [
              BookCover(book: _preview(), width: 170),
              const SizedBox(height: 8),
              if (_coverUrl.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() {
                    _coverUrl = '';
                    _coverPng = null;
                  }),
                  child: const Text('Use drawn cover instead'),
                ),
              Text(_pages > 0 ? '$_pages pages' : '', style: Theme.of(context).textTheme.bodySmall),
            ],
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: fields),
                          const SizedBox(width: 32),
                          preview,
                        ],
                      )
                    : Column(children: [preview, const SizedBox(height: 24), fields]),
              ),
            ),
          );
        },
      ),
    );
  }
}

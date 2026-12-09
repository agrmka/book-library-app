import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/supabase_book_repository.dart';
import '../models/book.dart';
import '../models/subject.dart';
import '../util/search.dart';
import '../widgets/book_widgets.dart';
import '../widgets/theme.dart';
import 'admin_state.dart';
import 'book_form.dart';

/// The library: every book with its status (Draft, Live, Hidden), what is
/// still missing, and tools to change many books at once.
class BooksPage extends StatefulWidget {
  const BooksPage({super.key, this.draftsOnly = false});

  /// Open on the Drafts view (used after a bulk upload).
  final bool draftsOnly;
  @override
  State<BooksPage> createState() => _BooksPageState();
}

/// Filter choice for books that no subject collects.
const noSubject = '(No subject)';

enum _View { all, live, draft, hidden, needsInfo }

class _BooksPageState extends State<BooksPage> {
  String _q = '';
  String? _cat;
  String? _lang;
  late _View _view = widget.draftsOnly ? _View.draft : _View.all;
  final Set<String> _selected = {};
  bool _busy = false;

  bool _inView(Book b, _View v) => switch (v) {
    _View.all => true,
    _View.live => b.status == BookStatus.live,
    _View.draft => b.status == BookStatus.draft,
    _View.hidden => b.status == BookStatus.hidden,
    _View.needsInfo => context.read<AdminState>().missingFor(b).isNotEmpty,
  };

  void _edit([Book? b]) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookFormScreen(book: b)));

  Future<void> _run(Future<void> Function() job, String done) async {
    setState(() => _busy = true);
    try {
      await job();
      if (mounted) {
        setState(_selected.clear);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Book> _picked(AdminState admin) => admin.books.where((b) => _selected.contains(b.id)).toList();

  Future<void> _setStatus(AdminState admin, BookStatus s) => _run(
    () => admin.saveMany(_picked(admin).map((b) => b.withStatus(s))),
    '${_selected.length} book(s) set to ${statusLabel(s)}',
  );

  Future<void> _setSubject(AdminState admin) async {
    final t = admin.tree;
    final pick = await showDialog<Subject>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Add ${_selected.length} book(s) to a subject'),
        children: [
          for (final top in t.topLevel)
            for (final x in t.withDescendants(top))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, x),
                child: Padding(
                  padding: EdgeInsets.only(left: 20.0 * (t.depth(x) - 1)),
                  child: Text(x.nameEn, style: TextStyle(fontWeight: x.parentId == null ? FontWeight.w600 : null)),
                ),
              ),
        ],
      ),
    );
    if (pick == null) return;
    final tag = pick.tags.isNotEmpty ? pick.tags.first : pick.nameEn;
    await _run(
      () => admin.saveMany(
        _picked(admin).map((b) => b.tags.any((x) => tagKey(x) == tagKey(tag)) ? b : b.copyWith(tags: [...b.tags, tag])),
      ),
      'Added to ${pick.nameEn} (tag "$tag")',
    );
  }

  Future<void> _remove(AdminState admin) async {
    final n = _selected.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove $n book(s)?'),
        content: const Text(
          'They will be removed from the library for everyone. '
          'To take books out of the app for a while, set them to Hidden instead.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => admin.deleteMany(Set.of(_selected)), 'Removed $n book(s)');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final c = Theme.of(context).colorScheme;
    final langs = admin.books.map((b) => b.language).toSet().toList()..sort();
    final base = admin.books.where((b) {
      if (_cat != null) {
        final tops = admin.tree.topLevelFor(b).map((x) => x.nameEn);
        if (_cat == noSubject ? tops.isNotEmpty : !tops.contains(_cat)) return false;
      }
      if (_lang != null && b.language != _lang) return false;
      return matchesQuery([b.titleEn, b.titleHi, b.authorEn, b.authorHi, ...b.tags].join(' '), _q);
    }).toList();
    final list = base.where((b) => _inView(b, _view)).toList()..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    _selected.removeWhere((id) => !admin.books.any((b) => b.id == id));
    final allPicked = list.isNotEmpty && list.every((b) => _selected.contains(b.id));

    Widget viewChip(_View v, String label) {
      final n = base.where((b) => _inView(b, v)).length;
      final warn = v == _View.needsInfo && n > 0;
      return ChoiceChip(
        label: Text('$label · $n'),
        selected: _view == v,
        onSelected: (_) => setState(() => _view = v),
        labelStyle: warn && _view != v ? TextStyle(color: c.error, fontWeight: FontWeight.w600) : null,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Add book'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (admin.online && SupabaseBookRepository.statusColumnMissing)
            MaterialBanner(
              leading: const Icon(Icons.info_outline),
              content: const Text(
                'Drafts need a small database update: run supabase/003_book_status.sql in the Supabase SQL editor. '
                'Until then a Draft is saved as Hidden.',
              ),
              actions: [const SizedBox.shrink()],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 300,
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search title, author, tag',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _q = v),
                    ),
                  ),
                  _Drop(
                    label: 'Subject',
                    value: _cat,
                    items: [for (final x in admin.tree.topLevel) x.nameEn, noSubject],
                    onChanged: (v) => setState(() => _cat = v),
                  ),
                  _Drop(label: 'Language', value: _lang, items: langs, onChanged: (v) => setState(() => _lang = v)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  viewChip(_View.all, 'All'),
                  viewChip(_View.live, 'Live'),
                  viewChip(_View.draft, 'Drafts'),
                  viewChip(_View.hidden, 'Hidden'),
                  viewChip(_View.needsInfo, 'Needs info'),
                ],
              ),
            ),
          ),
          if (_selected.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(12)),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${_selected.length} selected',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(width: 8),
                  for (final s in BookStatus.values)
                    _BarButton('Make ${statusLabel(s)}', _busy ? null : () => _setStatus(admin, s)),
                  _BarButton('Add to subject', _busy ? null : () => _setSubject(admin)),
                  _BarButton('Remove', _busy ? null : () => _remove(admin)),
                  _BarButton('Clear selection', () => setState(_selected.clear)),
                  if (_busy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
              ),
            ),
          const Divider(height: 1),
          if (list.isNotEmpty)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('Select all ${list.length} shown'),
              value: allPicked,
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selected.addAll(list.map((b) => b.id));
                } else {
                  _selected.removeAll(list.map((b) => b.id));
                }
              }),
            ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No books match.'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) => _BookRow(
                      book: list[i],
                      selected: _selected.contains(list[i].id),
                      onSelect: (v) => setState(() => v ? _selected.add(list[i].id) : _selected.remove(list[i].id)),
                      onOpen: () => _edit(list[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

String statusLabel(BookStatus s) => switch (s) {
  BookStatus.live => 'Live',
  BookStatus.draft => 'Draft',
  BookStatus.hidden => 'Hidden',
};

/// Coloured label for a book's status.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final BookStatus status;
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      BookStatus.live => (const Color(0xFFE3F0E6), const Color(0xFF1F5A2E)),
      BookStatus.draft => (const Color(0xFFFBEBD6), const Color(0xFF8A4A0E)),
      BookStatus.hidden => (const Color(0xFFECE7E1), const Color(0xFF55493E)),
    };
    return _Pill(statusLabel(status), bg, fg);
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.bg, this.fg);
  final String text;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
    ),
  );
}

class _BookRow extends StatelessWidget {
  const _BookRow({required this.book, required this.selected, required this.onSelect, required this.onOpen});
  final Book book;
  final bool selected;
  final ValueChanged<bool> onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final admin = context.watch<AdminState>();
    final b = book;
    return Material(
      color: selected ? saffronLight.withValues(alpha: 0.45) : Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              Checkbox(value: selected, onChanged: (v) => onSelect(v ?? false)),
              Opacity(
                opacity: b.status == BookStatus.live ? 1 : 0.55,
                child: BookCover(book: b, width: 40),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.displayTitle(), style: titleStyle(17, color: c.onSurface)),
                    if (b.secondaryTitle.isNotEmpty)
                      Text(b.secondaryTitle, style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  b.authorEn.isEmpty ? '—' : b.authorEn,
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(flex: 2, child: Text(b.language, style: const TextStyle(fontSize: 14))),
              Expanded(
                flex: 2,
                child: Text(
                  admin.tree.topLevelFor(b).map((x) => x.nameEn).join(', '),
                  style: const TextStyle(fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ),
              SizedBox(
                width: 80,
                child: Align(alignment: Alignment.centerLeft, child: StatusPill(b.status)),
              ),
              Expanded(
                flex: 3,
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final m in admin.missingFor(b))
                      _Pill(
                        switch (m) {
                          'Title check' => 'Check title',
                          'Rights check' => 'Check rights',
                          _ => 'No ${m.toLowerCase()}',
                        },
                        const Color(0xFFFBE3E0),
                        const Color(0xFF9A1B12),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton(this.label, this.onPressed);
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFF6E5A4A)),
      visualDensity: VisualDensity.compact,
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}

class _Drop extends StatelessWidget {
  const _Drop({required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButton<String?>(
    value: value,
    hint: Text(label),
    items: [
      DropdownMenuItem(value: null, child: Text('Any ${label.toLowerCase()}')),
      for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
    ],
    onChanged: onChanged,
  );
}

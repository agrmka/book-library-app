import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../util/search.dart';
import '../widgets/book_widgets.dart';
import 'admin_state.dart';
import 'book_form.dart';

class BooksPage extends StatefulWidget {
  const BooksPage({super.key});
  @override
  State<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends State<BooksPage> {
  String _q = '';
  String? _cat;
  String? _lang;
  bool _onlyHidden = false;

  Future<void> _confirmDelete(Book b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this book?'),
        content: Text(
          '“${b.titleEn}” will be removed from the library for everyone. '
          'If you only want to take it out of the app for a while, use “Hide” instead.',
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
    if (ok == true && mounted) {
      await context.read<AdminState>().deleteBook(b.id);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Removed “${b.titleEn}”')));
    }
  }

  void _edit([Book? b]) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookFormScreen(book: b)));

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final langs = admin.books.map((b) => b.language).toSet().toList()..sort();
    final list = admin.books.where((b) {
      if (_cat != null && b.category != _cat) return false;
      if (_lang != null && b.language != _lang) return false;
      if (_onlyHidden && !b.hidden) return false;
      return matchesQuery([b.titleEn, b.titleHi, b.authorEn, b.authorHi, ...b.tags].join(' '), _q);
    }).toList()..sort((a, b) => b.addedAt.compareTo(a.addedAt));

    return Scaffold(
      appBar: AppBar(
        title: Text('Books (${admin.books.length})'),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 320,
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
                  label: 'Category',
                  value: _cat,
                  items: admin.categories,
                  onChanged: (v) => setState(() => _cat = v),
                ),
                _Drop(label: 'Language', value: _lang, items: langs, onChanged: (v) => setState(() => _lang = v)),
                FilterChip(
                  label: const Text('Hidden only'),
                  selected: _onlyHidden,
                  onSelected: (v) => setState(() => _onlyHidden = v),
                ),
                Text('${list.length} shown', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No books match.'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final b = list[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: Opacity(
                          opacity: b.hidden ? 0.4 : 1,
                          child: BookCover(book: b, width: 40),
                        ),
                        title: Text(
                          b.titleHi.isEmpty ? b.titleEn : '${b.titleEn}  ·  ${b.titleHi}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: b.hidden ? Theme.of(context).hintColor : null,
                          ),
                        ),
                        subtitle: Text(
                          [
                            b.authorEn,
                            b.language,
                            b.category,
                            if (b.tags.isNotEmpty) b.tags.join(', '),
                            if (b.hidden) 'HIDDEN',
                          ].join('  ·  '),
                        ),
                        onTap: () => _edit(b),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: b.hidden ? 'Show in app' : 'Hide from app',
                              icon: Icon(b.hidden ? Icons.visibility_off : Icons.visibility_outlined),
                              onPressed: () => admin.setHidden(b, !b.hidden),
                            ),
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _edit(b),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(b),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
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
      DropdownMenuItem(value: null, child: Text('All ${label.toLowerCase()}s'.replaceAll('ys', 'ies'))),
      for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
    ],
    onChanged: onChanged,
  );
}

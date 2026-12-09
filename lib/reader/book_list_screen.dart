import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import 'home_screen.dart';

/// A list of books matching a filter (a category, language, or author).
class BookListScreen extends StatefulWidget {
  const BookListScreen({super.key, required this.title, required this.filter, this.showLanguageFilter = false});
  final String title;
  final bool Function(Book) filter;
  final bool showLanguageFilter;

  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
  String? _lang;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final base = app.books.where(widget.filter).toList()..sort((a, b) => a.titleEn.compareTo(b.titleEn));
    final langs = base.map((b) => b.language).toSet().toList()..sort();
    final list = _lang == null ? base : base.where((b) => b.language == _lang).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          if (widget.showLanguageFilter && langs.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(s.all),
                    selected: _lang == null,
                    onSelected: (_) => setState(() => _lang = null),
                  ),
                  for (final l in langs) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(s.language_(l)),
                      selected: _lang == l,
                      onSelected: (_) => setState(() => _lang = l),
                    ),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(s.nBooks(list.length), style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(s.noResults))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 88),
                    itemBuilder: (_, i) => BookTile(book: list[i], onTap: () => openBook(context, list[i])),
                  ),
          ),
        ],
      ),
    );
  }
}

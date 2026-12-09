import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import 'book_list_screen.dart';
import 'reader_screen.dart';

class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final String bookId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final book = app.bookById(bookId);
    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(s.noResults)),
      );
    }
    final t = Theme.of(context).textTheme;
    final last = app.lastPage[book.id];
    final marks = app.bookmarks.where((b) => b.bookId == book.id).toList()..sort((a, b) => a.page.compareTo(b.page));
    void read([int? page]) => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(bookId: book.id, initialPage: page ?? last ?? 1),
      ),
    );

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Center(child: BookCover(book: book, width: 150)),
          const SizedBox(height: 20),
          if (book.titleHi.isNotEmpty)
            Text(
              book.titleHi,
              textAlign: TextAlign.center,
              style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          Text(
            book.titleEn,
            textAlign: TextAlign.center,
            style: book.titleHi.isEmpty ? t.headlineSmall?.copyWith(fontWeight: FontWeight.w700) : t.titleMedium,
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    BookListScreen(title: book.displayAuthor(app.hindiUi), filter: (b) => b.authorEn == book.authorEn),
              ),
            ),
            child: Text(
              book.displayAuthor(app.hindiUi),
              textAlign: TextAlign.center,
              style: t.titleMedium?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: Icon(last == null ? Icons.menu_book : Icons.play_arrow),
            label: Text(last == null ? s.read : '${s.resume} · ${s.page} $last'),
            onPressed: read,
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _row(context, s.language, s.language_(book.language)),
                  _row(context, s.category, s.category_(book.category)),
                  if (book.pages > 0) _row(context, s.pagesLabel, '${book.pages}'),
                  if (book.year > 0) _row(context, s.year, '${book.year}'),
                ],
              ),
            ),
          ),
          if (book.tags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(s.tags, style: t.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final tag in book.tags)
                  ActionChip(
                    label: Text(tag),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BookListScreen(title: tag, filter: (b) => b.tags.contains(tag)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (book.description.isNotEmpty) ...[const SizedBox(height: 16), Text(book.description, style: t.bodyMedium)],
          if (marks.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(s.bookmarks, style: t.titleSmall),
            for (final m in marks)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.bookmark),
                title: Text('${s.page} ${m.page}'),
                onTap: () => read(m.page),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(k, style: TextStyle(color: Theme.of(context).hintColor)),
        ),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

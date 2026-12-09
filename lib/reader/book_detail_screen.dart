import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import '../widgets/theme.dart';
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
    final c = Theme.of(context).colorScheme;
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
          Center(child: BookCover(book: book, width: 140)),
          const SizedBox(height: 20),
          Text(
            book.displayTitle(),
            textAlign: TextAlign.center,
            style: titleStyle(26, color: c.onSurface),
          ),
          if (book.secondaryTitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                book.secondaryTitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: c.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookListScreen(
                    title: book.displayAuthor(app.hindiUi),
                    filter: (b) => b.authorEn == book.authorEn,
                  ),
                ),
              ),
              child: Text(
                '${book.displayAuthor(app.hindiUi)}  ›',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.secondary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  _fact(context, s.language, s.language_(book.language)),
                  _fact(context, s.subject, app.subjectLabel(book)),
                  if (book.pages > 0) _fact(context, s.pagesLabel, '${book.pages}'),
                  if (book.year > 0) _fact(context, s.year, '${book.year}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: Icon(last == null ? Icons.menu_book : Icons.play_arrow),
            label: Text(last == null ? s.read : '${s.resume} · ${s.page} $last'),
            onPressed: read,
          ),
          if (book.translator.isNotEmpty || book.source.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (book.translator.isNotEmpty) Text('${s.translator}: ${book.translator}', style: t.bodySmall),
            if (book.source.isNotEmpty) Text('${s.source}: ${book.source}', style: t.bodySmall),
          ],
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

  Widget _fact(BuildContext context, String k, String v) => Expanded(
    child: Column(
      children: [
        Text(k, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(
          v,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.2),
        ),
      ],
    ),
  );
}

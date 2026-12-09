import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import 'home_screen.dart';
import 'reader_screen.dart';

/// Reading history and bookmarks (stored only on this phone).
class MyBooksScreen extends StatelessWidget {
  const MyBooksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final history = app.continueReading;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.myBooks),
          bottom: TabBar(
            tabs: [
              Tab(text: s.history),
              Tab(text: s.bookmarks),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            history.isEmpty
                ? _Empty(Icons.history, s.noReading)
                : ListView.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 88),
                    itemBuilder: (_, i) {
                      final b = history[i];
                      return Dismissible(
                        key: ValueKey('h-${b.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => app.removeFromHistory(b.id),
                        child: BookTile(
                          book: b,
                          onTap: () => openBook(context, b),
                          trailing: Text(
                            '${s.page} ${app.lastPage[b.id]}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      );
                    },
                  ),
            app.bookmarks.isEmpty
                ? _Empty(Icons.bookmark_border, s.noBookmarks)
                : ListView(
                    children: [
                      for (final m in app.bookmarks)
                        if (app.bookById(m.bookId) case final b?)
                          ListTile(
                            leading: BookCover(book: b, width: 36),
                            title: Text(b.displayTitle(app.hindiUi)),
                            subtitle: Text('${s.page} ${m.page}'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => app.removeBookmark(m),
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ReaderScreen(bookId: b.id, initialPage: m.page),
                              ),
                            ),
                          ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Theme.of(context).hintColor),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

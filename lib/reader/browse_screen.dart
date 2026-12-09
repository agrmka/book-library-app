import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/theme.dart';
import 'book_list_screen.dart';
import 'subject_screen.dart';

/// Browse by category, language, or author.
class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    void push(String title, bool Function(dynamic) f, {bool langFilter = false}) => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookListScreen(title: title, filter: (b) => f(b), showLanguageFilter: langFilter),
      ),
    );

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.browse),
          bottom: TabBar(
            tabs: [
              Tab(text: s.categories),
              Tab(text: s.languages),
              Tab(text: s.authors),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              children: [
                for (final x in app.visibleChildren(null))
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: coverColor(x.nameEn),
                      child: Icon(categoryIcon(x.nameEn), color: Colors.white, size: 20),
                    ),
                    title: Text(x.name(app.hindiUi)),
                    subtitle: Text(
                      [
                        s.nBooks(app.tree.booksFor(x, app.books).length),
                        ...app.visibleChildren(x.id).map((k) => k.name(app.hindiUi)),
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openSubject(context, x),
                  ),
                if (app.otherBooks.isNotEmpty)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.more_horiz, size: 20)),
                    title: Text(s.otherBooks),
                    subtitle: Text(s.nBooks(app.otherBooks.length)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openSubject(context, null),
                  ),
              ],
            ),
            ListView(
              children: [
                for (final l in app.languages)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.translate, size: 20)),
                    title: Text(s.language_(l)),
                    subtitle: Text(s.nBooks(app.books.where((b) => b.language == l).length)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(s.language_(l), (b) => b.language == l),
                  ),
              ],
            ),
            ListView(
              children: [
                for (final e in app.authorCounts.entries)
                  ListTile(
                    leading: CircleAvatar(child: Text(app.authorDisplay(e.key).characters.first)),
                    title: Text(app.authorDisplay(e.key)),
                    subtitle: Text(s.nBooks(e.value)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(app.authorDisplay(e.key), (b) => b.authorEn == e.key),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

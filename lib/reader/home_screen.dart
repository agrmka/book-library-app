import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import '../widgets/theme.dart';
import 'book_detail_screen.dart';
import 'book_list_screen.dart';
import 'settings_screen.dart';

void openBook(BuildContext context, Book book) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetailScreen(bookId: book.id)));

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSearch});
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cont = app.continueReading;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.auto_stories, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Text(s.appName, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => app.setHindi(!app.hindiUi),
            child: Text(app.hindiUi ? 'English' : 'हिंदी', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          IconButton(
            tooltip: s.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: app.refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: InkWell(
                onTap: onOpenSearch,
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(s.searchHint, style: TextStyle(color: Theme.of(context).hintColor)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (app.books.isNotEmpty && app.books.every((b) => b.fileUrl.startsWith('asset:')))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Theme.of(context).hintColor),
                    const SizedBox(width: 6),
                    Expanded(child: Text(s.sampleNotice, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
            if (app.loadError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.cloud_off),
                    title: Text(s.couldNotOpen),
                    trailing: TextButton(onPressed: app.refresh, child: Text(s.retry)),
                  ),
                ),
              )
            else if (app.books.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Text(s.noBooksYet, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              ),
            if (cont.isNotEmpty) ...[
              SectionHeader(s.continueReading),
              SizedBox(
                height: 230,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: cont.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final b = cont[i];
                    final pg = app.lastPage[b.id] ?? 1;
                    return BookCard(
                      book: b,
                      progress: b.pages > 0 ? (pg / b.pages).clamp(0, 1).toDouble() : null,
                      onTap: () => openBook(context, b),
                    );
                  },
                ),
              ),
            ],
            SectionHeader(s.categories),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 2.6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final c in app.categories)
                    _CategoryTile(
                      name: c,
                      label: s.category_(c),
                      count: app.books.where((b) => b.category == c).length,
                    ),
                ],
              ),
            ),
            SectionHeader(
              s.recentlyAdded,
              seeAllLabel: s.seeAll,
              onSeeAll: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookListScreen(title: s.allBooks, filter: (_) => true),
                ),
              ),
            ),
            SizedBox(
              height: 210,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: app.recentlyAdded.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) =>
                    BookCard(book: app.recentlyAdded[i], onTap: () => openBook(context, app.recentlyAdded[i])),
              ),
            ),
            SectionHeader(s.languages),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in app.languages)
                    ActionChip(
                      avatar: const Icon(Icons.translate, size: 18),
                      label: Text('${s.language_(l)}  ·  ${app.books.where((b) => b.language == l).length}'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BookListScreen(title: s.language_(l), filter: (b) => b.language == l),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.name, required this.label, required this.count});
  final String name;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = categoryColors(name);
    final s = context.read<AppState>().s;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookListScreen(title: label, filter: (b) => b.category == name, showLanguageFilter: true),
        ),
      ),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(colors: [c[0], c[1]]),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(categoryIcon(name), color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  Text(s.nBooks(count), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

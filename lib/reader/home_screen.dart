import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/subject.dart';
import '../state/app_state.dart';
import '../widgets/book_widgets.dart';
import '../widgets/lotus.dart';
import '../widgets/theme.dart';
import 'book_detail_screen.dart';
import 'book_list_screen.dart';
import 'subject_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';

void openBook(BuildContext context, Book book) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetailScreen(bookId: book.id)));

/// Home: saffron top band with search, "continue reading", new books on a
/// light saffron shelf, subject tiles and languages.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSearch});
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final c = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cont = app.continueReading;
    final bandColor = dark ? const Color(0xFF5A2A06) : saffron;
    final shelfColor = dark ? const Color(0xFF2E2218) : saffronLight;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: app.refresh,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              // ---- Saffron band: name, language switch, settings, search ----
              Container(
                color: bandColor,
                padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 8, 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const LotusMark(width: 40),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            app.hindiUi ? 'ग्रन्थालय' : 'Granthalaya',
                            style: titleStyle(app.hindiUi ? 25 : 24, color: Colors.white, height: 1.2),
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0x99FFFFFF)),
                            minimumSize: const Size(48, 44),
                          ),
                          onPressed: () => app.setHindi(!app.hindiUi),
                          child: Text(
                            app.hindiUi ? 'English' : 'हिन्दी',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: s.settings,
                          color: Colors.white,
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () =>
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Material(
                        color: dark ? const Color(0xFF2A221D) : Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        child: InkWell(
                          onTap: onOpenSearch,
                          borderRadius: BorderRadius.circular(26),
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Icon(Icons.search, color: c.onSurfaceVariant),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    s.searchHint,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: c.onSurfaceVariant, fontSize: 15),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (app.books.isNotEmpty && app.books.every((b) => b.fileUrl.startsWith('asset:')))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: c.onSurfaceVariant),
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
                  child: Text(
                    s.noBooksYet,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

              // ---- Continue reading ----
              if (cont.isNotEmpty) _ContinueCard(book: cont.first),

              // ---- New books shelf ----
              if (app.recentlyAdded.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  color: shelfColor,
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    children: [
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
                        height: 216,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: app.recentlyAdded.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => BookCard(
                            book: app.recentlyAdded[i],
                            onTap: () => openBook(context, app.recentlyAdded[i]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ---- Subjects ----
              if (app.visibleChildren(null).isNotEmpty || app.otherBooks.isNotEmpty) ...[
                SectionHeader(s.categories),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.05,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    children: [
                      for (final x in app.visibleChildren(null))
                        _SubjectTile(
                          subject: x,
                          name: x.nameEn,
                          label: x.name(app.hindiUi),
                          count: app.tree.booksFor(x, app.books).length,
                        ),
                      if (app.otherBooks.isNotEmpty)
                        _SubjectTile(name: '', label: s.otherBooks, count: app.otherBooks.length),
                    ],
                  ),
                ),
              ],

              // ---- Languages ----
              if (app.languages.length > 1) ...[
                SectionHeader(s.languages),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final l in app.languages)
                        ActionChip(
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final c = Theme.of(context).colorScheme;
    final page = app.lastPage[book.id] ?? 1;
    final progress = book.pages > 0 ? (page / book.pages).clamp(0.0, 1.0) : null;
    void resume() => Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(bookId: book.id, initialPage: page),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: resume,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                BookCover(book: book, width: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.continueReading.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: c.secondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        book.displayTitle(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle(18, color: c.onSurface),
                      ),
                      Text(
                        book.pages > 0 ? '${s.page} $page / ${book.pages}' : '${s.page} $page',
                        style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
                      ),
                      if (progress != null) ...[
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: progress, minHeight: 4, borderRadius: BorderRadius.circular(2)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: s.resume, onPressed: resume, icon: const Icon(Icons.play_arrow)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({this.subject, required this.name, required this.label, required this.count});

  /// null for "Other books".
  final Subject? subject;
  final String name;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>().s;
    final c = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? Color.lerp(categoryAccent(name), Colors.white, 0.55)! : categoryAccent(name);
    return Material(
      color: dark ? const Color(0xFF2A221D) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: dark ? const Color(0xFF3A302A) : const Color(0xFFF0DFC6)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => openSubject(context, subject),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(subject == null ? Icons.more_horiz : categoryIcon(name), color: accent, size: 28),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, height: 1.15, fontWeight: FontWeight.w600, color: c.onSurface),
              ),
              Text(s.nBooks(count), style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

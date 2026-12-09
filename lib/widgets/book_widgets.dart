import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../state/app_state.dart';
import 'theme.dart';

/// A book cover. Uses the uploaded thumbnail if there is one, otherwise
/// draws a cover from the title and category colours.
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book, this.width = 110});
  final Book book;
  final double width;

  @override
  Widget build(BuildContext context) {
    final h = width * 1.45;
    final radius = BorderRadius.circular(width / 14);
    Widget drawn() {
      final c = categoryColors(book.category);
      final eng = book.language == 'English' || book.titleHi.isEmpty;
      final title = eng ? book.titleEn : book.titleHi;
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: c, begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        padding: EdgeInsets.all(width / 11),
        child: Column(
          children: [
            Icon(categoryIcon(book.category), color: Colors.white70, size: width / 5),
            const Spacer(),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: width / 8.5, height: 1.25),
            ),
            const Spacer(),
            Container(height: 1, width: width / 3, color: Colors.white54),
            SizedBox(height: width / 20),
            Text(
              !eng && book.authorHi.isNotEmpty ? book.authorHi : book.authorEn,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white70, fontSize: width / 13),
            ),
          ],
        ),
      );
    }

    return Container(
      width: width,
      height: h,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: book.coverUrl.isEmpty
            ? drawn()
            : book.coverUrl.startsWith('data:')
            ? Image.memory(
                base64Decode(book.coverUrl.split(',').last),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => drawn(),
              )
            : Image.network(book.coverUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => drawn()),
      ),
    );
  }
}

/// Cover + title, for horizontal shelves.
class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book, required this.onTap, this.progress});
  final Book book;
  final VoidCallback onTap;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final hi = context.watch<AppState>().hindiUi;
    return SizedBox(
      width: 116,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book),
              if (progress != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: progress, minHeight: 3, borderRadius: BorderRadius.circular(2)),
              ],
              const SizedBox(height: 6),
              Text(
                book.displayTitle(hi),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row in a list of books.
class BookTile extends StatelessWidget {
  const BookTile({super.key, required this.book, required this.onTap, this.trailing});
  final Book book;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final t = Theme.of(context).textTheme;
    final second = book.displayTitle(app.hindiUi) == book.titleHi ? book.titleEn : book.titleHi;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(book: book, width: 58),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.displayTitle(app.hindiUi), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  if (second.isNotEmpty)
                    Text(second, style: t.bodySmall?.copyWith(color: t.bodySmall?.color?.withValues(alpha: 0.7))),
                  const SizedBox(height: 4),
                  Text(book.displayAuthor(app.hindiUi), style: t.bodyMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [_Pill(s.language_(book.language)), _Pill(s.category_(book.category))],
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.secondaryContainer, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(fontSize: 11, color: c.onSecondaryContainer)),
    );
  }
}

/// Section header with optional "See all".
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onSeeAll, this.seeAllLabel});
  final String title;
  final VoidCallback? onSeeAll;
  final String? seeAllLabel;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ),
        if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text(seeAllLabel ?? 'See all')),
      ],
    ),
  );
}

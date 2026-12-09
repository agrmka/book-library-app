import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../state/app_state.dart';
import 'theme.dart';

/// A book cover. Shows the real cover image when there is one; otherwise
/// draws a cloth-bound cover with a thin gold frame and the title in
/// Devanagari (or English for English books).
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book, this.width = 110});
  final Book book;
  final double width;

  @override
  Widget build(BuildContext context) {
    final h = width * 1.45;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(width / 36),
      bottomLeft: Radius.circular(width / 36),
      topRight: Radius.circular(width / 16),
      bottomRight: Radius.circular(width / 16),
    );
    Widget drawn() {
      final small = width < 60;
      return Container(
        color: coverColor(book.category),
        padding: EdgeInsets.all(small ? 3 : width / 15),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xBFECCD82), width: small ? 0.6 : 1),
          ),
          padding: EdgeInsets.all(width / 16),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  book.displayTitle(),
                  textAlign: TextAlign.center,
                  maxLines: small ? 3 : 5,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle(
                    _coverTitleSize(book.displayTitle(), width),
                    color: const Color(0xFFF7E9C6),
                    height: 1.25,
                  ),
                ),
              ),
              if (!small && book.displayAuthor().isNotEmpty) ...[
                SizedBox(height: width / 18),
                Container(height: 0.8, width: width / 4, color: const Color(0x99ECCD82)),
                SizedBox(height: width / 18),
                Text(
                  book.displayAuthor(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: const Color(0xFFEAD6A4), fontSize: width / 12, height: 1.2),
                ),
              ],
            ],
          ),
        ),
      );
    }

    Widget image;
    if (book.coverUrl.isEmpty) {
      image = drawn();
    } else if (book.coverUrl.startsWith('data:')) {
      image = Image.memory(
        base64Decode(book.coverUrl.split(',').last),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => drawn(),
      );
    } else {
      image = Image.network(
        book.coverUrl,
        fit: BoxFit.cover,
        // Small decode size keeps memory low on long shelves.
        cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, _, _) => drawn(),
        loadingBuilder: (_, child, progress) => progress == null ? child : drawn(),
      );
    }

    return Semantics(
      label: book.displayTitle(),
      image: true,
      excludeSemantics: true,
      child: Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: const [BoxShadow(color: Color(0x47402010), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              // Spine shadow so every cover reads as a book.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width / 20,
                child: const ColoredBox(color: Color(0x2E000000)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Title size for a drawn cover: smaller when one word is too wide, so a
/// word like विवेकचूडामणि is never split across lines.
double _coverTitleSize(String title, double width) {
  final base = width / 7.2;
  final inner = width * (1 - 2 / 15 - 2 / 16) - 2;
  var widest = 0.0;
  for (final w in title.split(RegExp(r'\s+'))) {
    final tp = TextPainter(
      text: TextSpan(text: w, style: titleStyle(base)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    if (tp.width > widest) widest = tp.width;
    tp.dispose();
  }
  return widest > inner ? base * inner / widest * 0.96 : base;
}

/// Cover with title and author under it, for shelves and grids.
class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book, required this.onTap, this.progress, this.width = 108});
  final Book book;
  final VoidCallback onTap;
  final double? progress;
  final double width;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final c = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: width - 4),
              if (progress != null) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: progress, minHeight: 3, borderRadius: BorderRadius.circular(2)),
              ],
              const SizedBox(height: 8),
              Text(
                book.displayTitle(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titleStyle(14, color: c.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                book.displayAuthor(app.hindiUi),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.onSurfaceVariant, height: 1.2),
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
    final second = book.secondaryTitle;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(book: book, width: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.displayTitle(), style: titleStyle(18, color: t.titleMedium?.color)),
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
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
          ),
        ),
        if (onSeeAll != null) TextButton(onPressed: onSeeAll, child: Text(seeAllLabel ?? 'See all')),
      ],
    ),
  );
}

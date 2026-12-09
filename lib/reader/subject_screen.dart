import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/subject.dart';
import '../state/app_state.dart';
import '../widgets/theme.dart';
import 'book_list_screen.dart';

/// Open a subject: its branches as chips at the top, then all its books
/// (its own and its branches'). A null [subject] opens "Other books".
void openSubject(BuildContext context, Subject? subject) {
  final app = context.read<AppState>();
  final s = app.s;
  if (subject == null) {
    final ids = {for (final b in app.otherBooks) b.id};
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            BookListScreen(title: s.otherBooks, filter: (b) => ids.contains(b.id), showLanguageFilter: true),
      ),
    );
    return;
  }
  final path = app.tree.pathTo(subject);
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BookListScreen(
        title: subject.name(app.hindiUi),
        subtitle: path.length > 1 ? path.take(path.length - 1).map((x) => x.name(app.hindiUi)).join(' › ') : null,
        filter: (b) => app.tree.booksFor(subject, [b]).isNotEmpty,
        showLanguageFilter: true,
        header: _Branches(parent: subject),
      ),
    ),
  );
}

class _Branches extends StatelessWidget {
  const _Branches({required this.parent});
  final Subject parent;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final kids = app.visibleChildren(parent.id);
    if (kids.isEmpty) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      color: dark ? const Color(0xFF2A221D) : saffronLight.withValues(alpha: 0.55),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in kids)
            ActionChip(
              avatar: Icon(Icons.subdirectory_arrow_right, size: 18, color: dark ? saffronLight : saffron),
              label: Text(
                '${k.name(app.hindiUi)}  ·  ${app.tree.booksFor(k, app.books).length}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              onPressed: () => openSubject(context, k),
            ),
        ],
      ),
    );
  }
}

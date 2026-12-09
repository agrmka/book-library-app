import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../util/search.dart';
import '../widgets/book_widgets.dart';
import 'home_screen.dart';

/// Search titles, authors, tags and categories in Devanagari or English.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.focusNode});
  final FocusNode? focusNode;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _lang = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final q = _ctrl.text.trim();
    final results = q.isEmpty && _lang.isEmpty
        ? const []
        : app.books.where((b) {
            if (_lang.isNotEmpty && b.language != _lang) return false;
            final hay = [b.titleEn, b.titleHi, b.authorEn, b.authorHi, b.category, ...b.tags].join(' ');
            return matchesQuery(hay, q);
          }).toList();
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          focusNode: widget.focusNode,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: s.searchHint,
            border: InputBorder.none,
            suffixIcon: q.isEmpty
                ? null
                : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(_ctrl.clear)),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                ChoiceChip(label: Text(s.all), selected: _lang.isEmpty, onSelected: (_) => setState(() => _lang = '')),
                for (final l in app.languages) ...[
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
          Expanded(
            child: q.isEmpty && _lang.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.manage_search, size: 64, color: Theme.of(context).hintColor),
                          const SizedBox(height: 12),
                          Text(s.searchHint, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          Text('gita · गीता · ayurveda · तुलसीदास', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  )
                : results.isEmpty
                ? Center(child: Text(s.noResults))
                : ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 88),
                    itemBuilder: (_, i) => BookTile(book: results[i], onTap: () => openBook(context, results[i])),
                  ),
          ),
        ],
      ),
    );
  }
}

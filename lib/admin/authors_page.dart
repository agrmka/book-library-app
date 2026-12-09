import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../util/search.dart';
import '../widgets/theme.dart';
import 'admin_state.dart';

/// One list of authors. Fix a spelling once and every book follows;
/// rename one author to another's name to merge the two.
class AuthorsPage extends StatefulWidget {
  const AuthorsPage({super.key});
  @override
  State<AuthorsPage> createState() => _AuthorsPageState();
}

/// Name reduced for spotting duplicates: no titles like "Swami", loose spelling.
String authorKey(String name) {
  const honorifics = {
    'swami',
    'shri',
    'sri',
    'shree',
    'maharshi',
    'maharishi',
    'acharya',
    'acharyaji',
    'adi',
    'sant',
    'goswami',
    'pandit',
    'pt',
    'dr',
    'ji',
    'bhagwan',
    'bhagavan',
    'mahatma',
    'guru',
  };
  final words = name.toLowerCase().replaceAll(RegExp(r'[^a-zऀ-ॿ ]'), ' ').split(RegExp(r'\s+'));
  return searchKey(words.where((w) => w.isNotEmpty && !honorifics.contains(w)).join(' ')).replaceAll(' ', '');
}

class _AuthorsPageState extends State<AuthorsPage> {
  String _q = '';

  Future<void> _edit(AdminState admin, ({String en, String hi, int count}) a) async {
    final en = TextEditingController(text: a.en);
    final hi = TextEditingController(text: a.hi);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final other = admin.authorList.where((x) => x.en == en.text.trim() && x.en != a.en).firstOrNull;
          return AlertDialog(
            title: const Text('Edit author'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Changes ${a.count} book(s).'),
                  const SizedBox(height: 12),
                  Autocomplete<String>(
                    initialValue: TextEditingValue(text: a.en),
                    optionsBuilder: (v) => admin.authorList
                        .map((x) => x.en)
                        .where((x) => x != a.en && x.toLowerCase().contains(v.text.toLowerCase())),
                    onSelected: (v) => set(() {
                      en.text = v;
                      final h = admin.authorHiFor(v);
                      if (h != null) hi.text = h;
                    }),
                    fieldViewBuilder: (ctx, ctrl, focus, _) => TextField(
                      controller: ctrl,
                      focusNode: focus,
                      decoration: const InputDecoration(
                        labelText: 'Name in English letters',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) => set(() => en.text = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hi,
                    style: const TextStyle(fontFamily: titleFont, fontSize: 18),
                    decoration: const InputDecoration(labelText: 'Name in देवनागरी', border: OutlineInputBorder()),
                  ),
                  if (other != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'This merges “${a.en}” into “${other.en}”: all ${a.count + other.count} books will show one author.',
                      style: TextStyle(color: Theme.of(ctx).colorScheme.secondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(
                onPressed: en.text.trim().isEmpty ? null : () => Navigator.pop(ctx, true),
                child: Text(other != null ? 'Merge' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await admin.renameAuthor(a.en, en.text, hi.text);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Author updated')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final c = Theme.of(context).colorScheme;
    final all = admin.authorList;
    final byKey = <String, List<String>>{};
    for (final a in all) {
      byKey.putIfAbsent(authorKey(a.en), () => []).add(a.en);
    }
    final list = all.where((a) => matchesQuery('${a.en} ${a.hi}', _q)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Authors (${all.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search authors',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Fix a spelling once and every book follows. To merge two authors, rename one to the other.',
                    style: TextStyle(color: c.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final a = list[i];
                final twins = (byKey[authorKey(a.en)] ?? const []).where((x) => x != a.en).toList();
                return ListTile(
                  title: Text(a.en.isEmpty ? '(no author)' : a.en, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        a.hi.isEmpty ? 'No Devanagari spelling yet' : a.hi,
                        style: a.hi.isEmpty
                            ? TextStyle(color: c.error)
                            : const TextStyle(fontFamily: titleFont, fontSize: 16),
                      ),
                      if (twins.isNotEmpty)
                        Text(
                          'Same person as ${twins.join(', ')}?',
                          style: TextStyle(color: c.secondary, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${a.count} book${a.count == 1 ? '' : 's'}'),
                      const SizedBox(width: 12),
                      OutlinedButton(onPressed: () => _edit(admin, a), child: const Text('Edit')),
                    ],
                  ),
                  onTap: () => _edit(admin, a),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

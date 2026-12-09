import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/subject.dart';
import '../widgets/theme.dart';
import 'admin_state.dart';

/// Every tag in the library: how many books carry it, which subjects use
/// it, and possible duplicates (spelling variants) to merge.
class TagsPage extends StatefulWidget {
  const TagsPage({super.key});
  @override
  State<TagsPage> createState() => _TagsPageState();
}

class _TagsPageState extends State<TagsPage> {
  String _q = '';
  bool _onlyDuplicates = false;
  bool _busy = false;

  Future<void> _run(Future<void> Function() job, String done) async {
    setState(() => _busy = true);
    try {
      await job();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(AdminState admin, String tag, int count) async {
    final c = TextEditingController(text: tag);
    final to = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Rename “$tag”'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'New name'),
              ),
              const SizedBox(height: 10),
              Text(
                'Changes $count book(s) and any subject using this tag. '
                'Typing the name of another tag merges the two.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (to == null || to.isEmpty || to == tag) return;
    await _run(() => admin.renameTag(tag, to), 'Renamed “$tag” to “$to”');
  }

  Future<void> _merge(AdminState admin, String from, String into) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Merge tags?'),
        content: Text('Every book tagged “$from” will be tagged “$into” instead. “$from” disappears.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Merge into “$into”')),
        ],
      ),
    );
    if (ok == true) await _run(() => admin.renameTag(from, into), 'Merged “$from” into “$into”');
  }

  Future<void> _remove(AdminState admin, String tag, int count) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove the tag “$tag”?'),
        content: Text('It is taken off $count book(s) and off any subject. The books themselves stay.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove tag')),
        ],
      ),
    );
    if (ok == true) await _run(() => admin.renameTag(tag, ''), 'Removed “$tag”');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final tags = admin.tagList;
    // Possible duplicates: the tag with more books is suggested to keep.
    final dupes = <String, ({String tag, int count})>{};
    for (final a in tags) {
      for (final b in tags) {
        if (a.tag == b.tag || !similarTags(a.tag, b.tag)) continue;
        final keep = b.count > a.count || (b.count == a.count && b.tag.compareTo(a.tag) < 0);
        if (keep) dupes[a.tag] = b;
      }
    }
    final usedBy = <String, List<String>>{};
    for (final s in admin.tree.subjects) {
      for (final t in s.tags) {
        usedBy.putIfAbsent(tagKey(t), () => []).add(s.nameEn);
      }
    }
    final list = tags.where((t) {
      if (_onlyDuplicates && !dupes.containsKey(t.tag)) return false;
      return _q.isEmpty || t.tag.toLowerCase().contains(_q.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 320,
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search tags',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: Text('Possible duplicates · ${dupes.length}'),
                  selected: _onlyDuplicates,
                  onSelected: (v) => setState(() => _onlyDuplicates = v),
                  labelStyle: dupes.isNotEmpty && !_onlyDuplicates
                      ? TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)
                      : null,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Tags decide which subject a book appears under. Keep one spelling per idea: '
                'merge variants like “Ayurved” into “Ayurveda”.',
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No tags match.'))
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final t = list[i];
                      final d = dupes[t.tag];
                      final subjects = usedBy[tagKey(t.tag)] ?? const [];
                      return ListTile(
                        title: Text(t.tag, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('${t.count} book${t.count == 1 ? '' : 's'}'),
                            if (subjects.isNotEmpty)
                              Text('used by: ${subjects.join(', ')}', style: const TextStyle(color: saffron)),
                            if (subjects.isEmpty) const Text('not in any subject', style: TextStyle(color: muted)),
                            if (d != null)
                              ActionChip(
                                avatar: const Icon(Icons.merge_type, size: 16),
                                label: Text('Same as “${d.tag}” (${d.count})? Merge'),
                                onPressed: _busy ? null : () => _merge(admin, t.tag, d.tag),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Rename or merge',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: _busy ? null : () => _rename(admin, t.tag, t.count),
                            ),
                            IconButton(
                              tooltip: 'Remove from all books',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy ? null : () => _remove(admin, t.tag, t.count),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

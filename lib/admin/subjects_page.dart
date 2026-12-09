import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/subject.dart';
import '../widgets/theme.dart';
import 'admin_state.dart';

/// Super-admin: build the subject tree. Each subject collects the books
/// that carry any of its tags; branches sit under a subject, up to
/// [SubjectTree.maxDepth] levels.
class SubjectsPage extends StatelessWidget {
  const SubjectsPage({super.key});

  Future<void> _edit(BuildContext context, {Subject? subject, Subject? parent}) async {
    final admin = context.read<AdminState>();
    final res = await showDialog<_Edited>(
      context: context,
      builder: (_) => _SubjectDialog(subject: subject, parent: parent, allTags: [for (final t in admin.tagList) t.tag]),
    );
    if (res == null || !context.mounted) return;
    try {
      if (subject == null) {
        await admin.addSubject(parentId: parent?.id, nameEn: res.nameEn, nameHi: res.nameHi, tags: res.tags);
      } else {
        await admin.saveSubject(subject.copyWith(nameEn: res.nameEn, nameHi: res.nameHi, tags: res.tags));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  Future<void> _delete(BuildContext context, Subject s) async {
    final admin = context.read<AdminState>();
    final branches = admin.tree.withDescendants(s).length - 1;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove “${s.nameEn}”?'),
        content: Text(
          '${branches > 0 ? 'Its $branches branch(es) will be removed too. ' : ''}'
          'No books are deleted: they keep their tags, and any book no other subject collects '
          'will show under “Other books”.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok == true) await admin.deleteSubject(s);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    final t = admin.tree;
    final live = admin.books.where((b) => !b.hidden).toList();
    final others = t.otherBooks(live).length;

    List<Widget> rows(Subject s) {
      final d = t.depth(s);
      final kids = t.childrenOf(s.parentId);
      final i = kids.indexWhere((x) => x.id == s.id);
      final n = t.booksFor(s, live).length;
      return [
        Padding(
          padding: EdgeInsets.only(left: 12 + 32.0 * (d - 1), right: 8),
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 3),
            elevation: 0,
            color: d == 1 ? saffronLight.withValues(alpha: 0.5) : null,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ListTile(
              leading: Icon(d == 1 ? Icons.folder_outlined : Icons.subdirectory_arrow_right, color: saffron),
              title: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: s.nameEn,
                      style: TextStyle(fontWeight: d == 1 ? FontWeight.w700 : FontWeight.w600),
                    ),
                    if (s.nameHi.isNotEmpty)
                      TextSpan(
                        text: '   ${s.nameHi}',
                        style: titleStyle(15, color: muted),
                      ),
                  ],
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('$n live book${n == 1 ? '' : 's'}  ·  tags: ', style: const TextStyle(fontSize: 13)),
                    if (s.tags.isEmpty)
                      const Text('none yet', style: TextStyle(fontSize: 13, color: Color(0xFF9A1B12))),
                    for (final tag in s.tags)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(tag, style: const TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (d < SubjectTree.maxDepth)
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Branch'),
                      onPressed: () => _edit(context, parent: s),
                    ),
                  IconButton(
                    tooltip: 'Move up',
                    icon: const Icon(Icons.arrow_upward, size: 20),
                    onPressed: i > 0 ? () => admin.moveSubject(s, -1) : null,
                  ),
                  IconButton(
                    tooltip: 'Move down',
                    icon: const Icon(Icons.arrow_downward, size: 20),
                    onPressed: i < kids.length - 1 ? () => admin.moveSubject(s, 1) : null,
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(context, subject: s),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, s),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final c in t.childrenOf(s.id)) ...rows(c),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subjects', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (!admin.treeIsLegacy)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add top-level subject'),
                onPressed: () => _edit(context),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (admin.treeIsLegacy)
            const MaterialBanner(
              content: Text(
                'The database needs a one-time update before you can build the subject tree. '
                'Run supabase/004_subject_tree.sql in the Supabase SQL editor, then reload this page. '
                'Until then the app shows the old flat subject list.',
              ),
              leading: Icon(Icons.info_outline),
              actions: [SizedBox.shrink()],
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Text(
              'A subject shows every book that has any of its tags, plus the books of its branches. '
              'A book can appear under several subjects. Books no subject collects show under “Other books”.',
            ),
          ),
          for (final s in t.topLevel) ...rows(s),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 3, 8, 3),
            child: Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListTile(
                leading: const Icon(Icons.more_horiz, color: muted),
                title: const Text('Other books   अन्य पुस्तकें', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '$others live book${others == 1 ? '' : 's'} · automatic: books that no subject above collects',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef _Edited = ({String nameEn, String nameHi, List<String> tags});

class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog({this.subject, this.parent, required this.allTags});
  final Subject? subject;
  final Subject? parent;
  final List<String> allTags;
  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final _en = TextEditingController(text: widget.subject?.nameEn);
  late final _hi = TextEditingController(text: widget.subject?.nameHi);
  final _tag = TextEditingController();
  late List<String> _tags = List.of(widget.subject?.tags ?? const []);

  /// For a new subject, its own name becomes its first tag until the
  /// admin picks tags.
  bool get _autoTag => widget.subject == null && _tags.isEmpty;

  void _add(String t) {
    t = t.trim();
    if (t.isEmpty || _tags.any((x) => tagKey(x) == tagKey(t))) return;
    // Reuse the existing spelling of a tag, so "ayurveda" joins "Ayurveda".
    final known = widget.allTags.where((x) => tagKey(x) == tagKey(t)).firstOrNull;
    setState(() {
      _tags = [..._tags, known ?? t];
      _tag.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.subject != null
        ? 'Edit subject'
        : widget.parent != null
        ? 'New branch under “${widget.parent!.nameEn}”'
        : 'New top-level subject';
    final suggestions = widget.allTags.where((t) => !_tags.any((x) => tagKey(x) == tagKey(t))).toList();
    final q = _tag.text.trim().toLowerCase();
    final shown = (q.isEmpty ? suggestions : suggestions.where((t) => t.toLowerCase().contains(q))).take(24);
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _en,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Name in English *', hintText: 'e.g. Classical texts'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _hi,
                decoration: const InputDecoration(labelText: 'Name in Hindi', hintText: 'e.g. शास्त्रीय ग्रन्थ'),
              ),
              const SizedBox(height: 16),
              Text('Books with any of these tags appear here', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (_autoTag && _en.text.trim().isNotEmpty)
                    Chip(
                      label: Text('${_en.text.trim()}  (from the name)'),
                      avatar: const Icon(Icons.auto_awesome, size: 16),
                    ),
                  for (final t in _tags)
                    InputChip(
                      label: Text(t),
                      onDeleted: () => setState(() => _tags = _tags.where((x) => x != t).toList()),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tag,
                      decoration: const InputDecoration(labelText: 'Add a tag', hintText: 'type to search or add'),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _add,
                    ),
                  ),
                  IconButton.filledTonal(onPressed: () => _add(_tag.text), icon: const Icon(Icons.add)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final t in shown)
                    ActionChip(
                      label: Text(t, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _add(t),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _en.text.trim().isEmpty
              ? null
              : () {
                  if (_tag.text.trim().isNotEmpty) _add(_tag.text);
                  final tags = _tags.isEmpty ? [_en.text.trim()] : _tags;
                  Navigator.pop(context, (nameEn: _en.text.trim(), nameHi: _hi.text.trim(), tags: tags));
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

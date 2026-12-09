import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../widgets/theme.dart';
import 'admin_state.dart';

/// Super-admin only: add, rename, remove categories.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  Future<String?> _ask(BuildContext context, String title, [String initial = '']) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Category name (English)'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Save')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add category'),
              onPressed: () async {
                final n = await _ask(context, 'New category');
                if (n != null) await admin.addCategory(n);
              },
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Every book has one main category. Use tags for everything else (e.g. “Commentary”, “Classical”).',
            ),
          ),
          for (final c in admin.categories)
            Builder(
              builder: (context) {
                final count = admin.books.where((b) => b.category == c).length;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: categoryColors(c)[0],
                    child: Icon(categoryIcon(c), color: Colors.white, size: 20),
                  ),
                  title: Text(c),
                  subtitle: Text('$count books'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Rename',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final n = await _ask(context, 'Rename category', c);
                          if (n != null) await admin.renameCategory(c, n);
                        },
                      ),
                      IconButton(
                        tooltip: count > 0 ? 'Move its books to another category first' : 'Remove',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: count > 0 ? null : () => admin.deleteCategory(c),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import 'admin_state.dart';

/// Super-admin only: who can manage books.
class TeamPage extends StatelessWidget {
  const TeamPage({super.key});

  Future<void> _add(BuildContext context) async {
    final admin = context.read<AdminState>();
    final email = TextEditingController();
    final name = TextEditingController();
    var role = AdminRole.editor;
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Add team member'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<AdminRole>(
                  segments: const [
                    ButtonSegment(value: AdminRole.editor, label: Text('Editor')),
                    ButtonSegment(value: AdminRole.superAdmin, label: Text('Super-admin')),
                  ],
                  selected: {role},
                  onSelectionChanged: (v) => set(() => role = v.first),
                ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(err!, style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 8),
                const Text('You will get a temporary password to pass on to them.', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final (e, temp) = await admin.addMember(email.text, name.text, role);
                if (e != null) {
                  set(() => err = e);
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (temp != null && context.mounted) {
                  await showDialog<void>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Member added'),
                      content: SelectableText(
                        'Send these sign-in details to ${email.text.trim()} privately (e.g. WhatsApp):\n\n'
                        'Email: ${email.text.trim().toLowerCase()}\nTemporary password: $temp\n\n'
                        'Ask them to change the password after signing in (key icon, bottom left).',
                      ),
                      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
                    ),
                  );
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.person_add),
              label: const Text('Add member'),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Super-admins can do everything. Editors can add, edit, hide and remove books.'),
          ),
          for (final u in admin.team)
            ListTile(
              leading: CircleAvatar(child: Text(u.name.characters.first.toUpperCase())),
              title: Text(u.name),
              subtitle: Text(u.email),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Chip(label: Text(u.role == AdminRole.superAdmin ? 'Super-admin' : 'Editor')),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: u.email == admin.user?.email ? 'You can’t remove yourself' : 'Remove',
                    icon: const Icon(Icons.person_remove_outlined),
                    onPressed: u.email == admin.user?.email
                        ? null
                        : () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text('Remove ${u.name}?'),
                                content: const Text('They will no longer be able to sign in to the admin site.'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
                                ],
                              ),
                            );
                            if (ok != true) return;
                            final e = await admin.removeMember(u);
                            if (e != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
                            }
                          },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

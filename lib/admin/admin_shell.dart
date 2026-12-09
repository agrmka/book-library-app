import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_state.dart';
import 'authors_page.dart';
import 'books_page.dart';
import 'bulk_upload_page.dart';
import 'subjects_page.dart';
import 'tags_page.dart';
import 'login_screen.dart';
import 'team_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminState>();
    if (admin.loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (admin.user == null) return const AdminLoginScreen();

    final pages = <(IconData, String, Widget)>[
      (Icons.library_books_outlined, 'Library', const BooksPage()),
      (Icons.cloud_upload_outlined, 'Bulk upload', const BulkUploadPage()),
      (Icons.person_outline, 'Authors', const AuthorsPage()),
      if (admin.isSuperAdmin) (Icons.account_tree_outlined, 'Subjects', const SubjectsPage()),
      if (admin.isSuperAdmin) (Icons.sell_outlined, 'Tags', const TagsPage()),
      if (admin.isSuperAdmin) (Icons.group_outlined, 'Team', const TeamPage()),
    ];
    final i = _i.clamp(0, pages.length - 1);

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: i,
            onDestinationSelected: (v) => setState(() => _i = v),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Icon(Icons.auto_stories, size: 32, color: Theme.of(context).colorScheme.primary),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: '${admin.user!.name}\n${admin.user!.email}',
                        child: CircleAvatar(child: Text(admin.user!.name.characters.first.toUpperCase())),
                      ),
                      const SizedBox(height: 4),
                      if (admin.online)
                        IconButton(
                          tooltip: 'Change my password',
                          icon: const Icon(Icons.key_outlined),
                          onPressed: () => _changePassword(context, admin),
                        ),
                      if (admin.isSuperAdmin && admin.repo.canReset)
                        IconButton(
                          tooltip: 'Reset demo data',
                          icon: const Icon(Icons.restart_alt),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Reset demo data?'),
                                content: const Text(
                                  'Puts the 18 sample books and default categories back. Only affects this browser.',
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
                                ],
                              ),
                            );
                            if (ok == true) await admin.resetDemoData();
                          },
                        ),
                      IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout), onPressed: admin.signOut),
                    ],
                  ),
                ),
              ),
            ),
            destinations: [for (final p in pages) NavigationRailDestination(icon: Icon(p.$1), label: Text(p.$2))],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                if (admin.error != null)
                  MaterialBanner(
                    content: Text(admin.error!),
                    actions: [TextButton(onPressed: admin.refresh, child: const Text('Try again'))],
                  ),
                Expanded(child: pages[i].$3),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changePassword(BuildContext context, AdminState admin) async {
    final c = TextEditingController();
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Change my password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: c,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password (10+ characters)'),
              ),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(err!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final e = await admin.changePassword(c.text);
                if (e == null) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
                  }
                } else {
                  set(() => err = e);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

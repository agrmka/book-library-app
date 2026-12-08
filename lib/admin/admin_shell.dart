import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'admin_state.dart';
import 'books_page.dart';
import 'categories_page.dart';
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
      (Icons.library_books_outlined, 'Books', const BooksPage()),
      if (admin.isSuperAdmin) (Icons.category_outlined, 'Categories', const CategoriesPage()),
      if (admin.isSuperAdmin) (Icons.group_outlined, 'Team', const TeamPage()),
    ];
    final i = _i.clamp(0, pages.length - 1);

    return Scaffold(
      body: Row(children: [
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
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Tooltip(
                    message: '${admin.user!.name}\n${admin.user!.email}',
                    child: CircleAvatar(child: Text(admin.user!.name.characters.first.toUpperCase())),
                  ),
                  const SizedBox(height: 4),
                  if (admin.isSuperAdmin)
                    IconButton(
                      tooltip: 'Reset demo data',
                      icon: const Icon(Icons.restart_alt),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reset demo data?'),
                            content: const Text('Puts the 18 sample books and default categories back. Only affects this browser.'),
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
                ]),
              ),
            ),
          ),
          destinations: [
            for (final p in pages) NavigationRailDestination(icon: Icon(p.$1), label: Text(p.$2)),
          ],
        ),
        const VerticalDivider(width: 1),
        Expanded(child: pages[i].$3),
      ]),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'browse_screen.dart';
import 'home_screen.dart';
import 'my_books_screen.dart';
import 'search_screen.dart';
import 'welcome_screen.dart';

/// Bottom navigation: Home, Browse, Search, My Books.
class ReaderShell extends StatefulWidget {
  const ReaderShell({super.key});
  @override
  State<ReaderShell> createState() => _ReaderShellState();
}

class _ReaderShellState extends State<ReaderShell> {
  int _tab = 0;
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _tab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    if (!app.languageChosen) return const WelcomeScreen();
    if (app.loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(onOpenSearch: _openSearch),
          const BrowseScreen(),
          SearchScreen(focusNode: _searchFocus),
          const MyBooksScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => i == 2 ? _openSearch() : setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: s.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: s.browse,
          ),
          NavigationDestination(icon: const Icon(Icons.search), label: s.search),
          NavigationDestination(
            icon: const Icon(Icons.bookmarks_outlined),
            selectedIcon: const Icon(Icons.bookmarks),
            label: s.myBooks,
          ),
        ],
      ),
    );
  }
}

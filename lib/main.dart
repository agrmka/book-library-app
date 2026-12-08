import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/book_repository.dart';
import 'reader/reader_shell.dart';
import 'state/app_state.dart';
import 'util/cache_service.dart';
import 'widgets/theme.dart';

/// Reader app (Android). The admin website starts from main_admin.dart.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  trimBookCache();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(LocalBookRepository())..load(),
      child: const LibraryApp(),
    ),
  );
}

class LibraryApp extends StatelessWidget {
  const LibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: app.s.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: app.themeMode,
      home: const ReaderShell(),
    );
  }
}

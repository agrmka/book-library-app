import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/book_repository.dart';
import 'data/supabase_book_repository.dart';
import 'reader/reader_shell.dart';
import 'state/app_state.dart';
import 'util/cache_service.dart';
import 'widgets/theme.dart';

/// Reader app (Android). The admin website starts from main_admin.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  trimBookCache();
  if (useOnlineLibrary) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(useOnlineLibrary ? SupabaseBookRepository() : LocalBookRepository())..load(),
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

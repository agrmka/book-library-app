import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin/admin_shell.dart';
import 'admin/admin_state.dart';
import 'config.dart';
import 'data/book_repository.dart';
import 'data/supabase_book_repository.dart';
import 'widgets/theme.dart';

/// Admin website, opened in a browser on a laptop.
/// Build with: flutter build web -t lib/main_admin.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize();
  if (useOnlineLibrary) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) => AdminState(useOnlineLibrary ? SupabaseBookRepository() : LocalBookRepository())..load(),
      child: MaterialApp(
        title: 'Granthalay Admin',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        home: const AdminShell(),
      ),
    ),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';

import 'admin/admin_shell.dart';
import 'admin/admin_state.dart';
import 'data/book_repository.dart';
import 'widgets/theme.dart';

/// Admin website, opened in a browser on a laptop.
/// Build with: flutter build web -t lib/main_admin.dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AdminState(LocalBookRepository())..load(),
      child: MaterialApp(
        title: 'Granthalaya Admin',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        home: const AdminShell(),
      ),
    ),
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../util/cache_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.appLanguage, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('English')),
              ButtonSegment(value: true, label: Text('हिंदी')),
            ],
            selected: {app.hindiUi},
            onSelectionChanged: (v) => app.setHindi(v.first),
          ),
          const SizedBox(height: 24),
          Text(s.theme, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(s.themeSystem)),
              ButtonSegment(value: ThemeMode.light, label: Text(s.themeLight)),
              ButtonSegment(value: ThemeMode.dark, label: Text(s.themeDark)),
            ],
            selected: {app.themeMode},
            onSelectionChanged: (v) => app.setTheme(v.first),
          ),
          const SizedBox(height: 24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cleaning_services_outlined),
            title: Text(s.clearCache),
            onTap: () async {
              await clearBookCache();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.cacheCleared)));
              }
            },
          ),
          const Divider(height: 32),
          Text(s.about, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Text(s.aboutText),
          const SizedBox(height: 8),
          Text('Version 0.1.0', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

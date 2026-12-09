import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/lotus.dart';
import '../widgets/theme.dart';

/// Shown once, on first launch: pick Hindi or English menus.
/// No sign-up: readers go straight into the library.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final s = app.s;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF1C1714) : const Color(0xFFFFF4E6),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 76),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      LotusMark(width: 150, color: dark ? const Color(0xFFFFB778) : saffron, strokeWidth: 2),
                      const SizedBox(height: 12),
                      Text('ग्रन्थालय', style: titleStyle(42, color: dark ? const Color(0xFFFFB4A8) : maroon)),
                      Text('GRANTHALAYA', style: TextStyle(fontSize: 13, letterSpacing: 2, color: c.onSurfaceVariant)),
                      const SizedBox(height: 16),
                      Text(
                        s.welcomeTagline,
                        textAlign: TextAlign.center,
                        style: titleStyle(19, color: c.onSurface, height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.welcomeTaglineEn,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: c.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(s.chooseLanguage, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        onPressed: () => app.setHindi(true),
                        child: Text('हिन्दी', style: titleStyle(21, color: c.onPrimary, height: 1.1)),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          side: BorderSide(color: c.primary, width: 1.5),
                          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: 'Mukta'),
                        ),
                        onPressed: () => app.setHindi(false),
                        child: const Text('English'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.welcomeNote,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

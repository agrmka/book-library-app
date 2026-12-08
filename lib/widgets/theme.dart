import 'package:material_ui/material_ui.dart';

/// Warm saffron / maroon palette on paper-like backgrounds.
const saffron = Color(0xFFE07A1F);
const maroon = Color(0xFF7A1E1E);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: saffron,
    brightness: brightness,
    primary: dark ? const Color(0xFFFFB778) : maroon,
    secondary: saffron,
    surface: dark ? const Color(0xFF1C1714) : const Color(0xFFFFFBF5),
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF2A221D) : const Color(0xFFFFF3E3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}

/// Each category gets its own cover colours.
List<Color> categoryColors(String category) {
  const palettes = <String, List<Color>>{
    'Vedas & Upanishads': [Color(0xFF8E3B12), Color(0xFFD9822B)],
    'Bhagavad Gita': [Color(0xFF7A1E1E), Color(0xFFE0A030)],
    'Yoga': [Color(0xFF1F5F5B), Color(0xFF6DB3A0)],
    'Ayurveda': [Color(0xFF2F5D1E), Color(0xFF9BBF4A)],
    'Epics & Puranas': [Color(0xFF4A2370), Color(0xFFC0679A)],
    'Bhakti & Stotras': [Color(0xFFB0341C), Color(0xFFF2A65A)],
    'Vedanta': [Color(0xFF1D3B6B), Color(0xFF6C9BD2)],
  };
  final p = palettes[category];
  if (p != null) return p;
  final h = category.hashCode.abs() % 360;
  return [HSLColor.fromAHSL(1, h.toDouble(), 0.5, 0.3).toColor(), HSLColor.fromAHSL(1, h.toDouble(), 0.55, 0.55).toColor()];
}

IconData categoryIcon(String category) => switch (category) {
      'Vedas & Upanishads' => Icons.local_fire_department_outlined,
      'Bhagavad Gita' => Icons.auto_stories_outlined,
      'Yoga' => Icons.self_improvement,
      'Ayurveda' => Icons.spa_outlined,
      'Epics & Puranas' => Icons.castle_outlined,
      'Bhakti & Stotras' => Icons.music_note_outlined,
      'Vedanta' => Icons.brightness_5_outlined,
      _ => Icons.menu_book_outlined,
    };

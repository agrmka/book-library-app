import 'package:material_ui/material_ui.dart';

/// Look agreed with Manish (Dec 9): saffron on the home and browse screens,
/// calm paper colours inside the book reader.
///
/// Saffron is a deeper shade than a bright orange so white text on it
/// passes Google's 4.5:1 contrast rule.
const saffron = Color(0xFFC2570C);
const saffronLight = Color(0xFFFFE7CC);
const maroon = Color(0xFF8A1C14);
const paper = Color(0xFFFBF6EC);
const ink = Color(0xFF2B1D14);
const muted = Color(0xFF6E5A4A);
const line = Color(0xFFEFE3CF);

/// Font for book titles (Devanagari and Latin). Menus use Mukta.
const titleFont = 'TiroDevanagari';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: saffron,
    brightness: brightness,
    primary: dark ? const Color(0xFFFFB778) : saffron,
    onPrimary: dark ? const Color(0xFF3A1A00) : Colors.white,
    secondary: dark ? const Color(0xFFFFB4A8) : maroon,
    surface: dark ? const Color(0xFF1C1714) : paper,
    onSurface: dark ? const Color(0xFFF1E6D8) : ink,
    onSurfaceVariant: dark ? const Color(0xFFCDBFAF) : muted,
    outlineVariant: dark ? const Color(0xFF3A302A) : line,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Mukta',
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
      color: dark ? const Color(0xFF2A221D) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: dark ? const Color(0xFF3A302A) : line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(fontFamily: 'Mukta', fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF221B17) : Colors.white,
      indicatorColor: dark ? const Color(0xFF5A3410) : saffronLight,
    ),
    chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}

/// Style for a book title: the Devanagari-friendly serif.
TextStyle titleStyle(double size, {Color? color, double height = 1.3}) =>
    TextStyle(fontFamily: titleFont, fontSize: size, height: height, color: color);

/// Cloth colour for drawn covers, one per subject.
Color coverColor(String category) {
  const colors = <String, Color>{
    'Vedas & Upanishads': Color(0xFF8C5A16),
    'Bhagavad Gita': Color(0xFF7A1A12),
    'Yoga': Color(0xFF23365E),
    'Ayurveda': Color(0xFF2F5A3A),
    'Epics & Puranas': Color(0xFF6B2A12),
    'Bhakti & Stotras': Color(0xFF5B2A5E),
    'Vedanta': Color(0xFF1F4E55),
  };
  final c = colors[category];
  if (c != null) return c;
  final h = category.hashCode.abs() % 360;
  return HSLColor.fromAHSL(1, h.toDouble(), 0.45, 0.26).toColor();
}

/// Icon colour for a subject tile (same family as the cover colour).
Color categoryAccent(String category) => coverColor(category);

IconData categoryIcon(String category) => switch (category) {
  'Vedas & Upanishads' => Icons.local_fire_department_outlined,
  'Bhagavad Gita' => Icons.auto_stories_outlined,
  'Yoga' => Icons.self_improvement,
  'Ayurveda' => Icons.spa_outlined,
  'Epics & Puranas' => Icons.account_balance_outlined,
  'Bhakti & Stotras' => Icons.music_note_outlined,
  'Vedanta' => Icons.brightness_5_outlined,
  _ => Icons.menu_book_outlined,
};

import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  // XEVRONA premium brand palette.
  static const navy = Color(0xFF102A43);
  static const navySoft = Color(0xFF263F60);
  static const cream = Color(0xFFF5EBDD);
  static const paper = Color(0xFFFFFAF2);
  static const champagne = Color(0xFFD8C3A5);
  static const gold = champagne;
  static const ink = Color(0xFF172B3A);
  static const muted = Color(0xFF687887);
  static const border = Color(0xFFE5D8C5);
  static const success = Color(0xFF287A57);
  static const sale = Color(0xFFB9473E);

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navy,
          brightness: Brightness.dark,
          primary: champagne,
          secondary: const Color(0xFF9FB3C8),
          surface: const Color(0xFF172B3A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0D1822),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0D1822),
          foregroundColor: Colors.white,
          iconTheme: IconThemeData(color: champagne),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF172B3A),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF34495E)),
          ),
        ),
        dividerColor: const Color(0xFF34495E),
        textTheme: Typography.material2021().white,
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF0D1822),
          indicatorColor: champagne.withValues(alpha: 0.24),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          iconTheme:
              WidgetStateProperty.all(const IconThemeData(color: champagne)),
        ),
      );
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: navy,
      brightness: Brightness.light,
      primary: navy,
      onPrimary: Colors.white,
      secondary: navySoft,
      onSecondary: Colors.white,
      tertiary: champagne,
      surface: paper,
      onSurface: ink,
      error: sale,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: cream,
      canvasColor: cream,
      dividerColor: border,
      appBarTheme: const AppBarTheme(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        iconTheme: IconThemeData(color: champagne),
      ),
      cardTheme: CardThemeData(
        color: paper,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: navy.withValues(alpha: 0.07),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border),
        ),
      ),
      textTheme: Typography.material2021().black.apply(
            bodyColor: ink,
            displayColor: navy,
          ),
      iconTheme: const IconThemeData(color: navySoft),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        hintStyle: const TextStyle(color: muted),
        labelStyle: const TextStyle(color: navySoft),
        prefixIconColor: navySoft,
        suffixIconColor: navySoft,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: navy, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: navy.withValues(alpha: 0.18),
          disabledForegroundColor: navy.withValues(alpha: 0.55),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          side: const BorderSide(color: champagne),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navy,
        indicatorColor: champagne.withValues(alpha: 0.24),
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            fontSize: 12,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? champagne : Colors.white70);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const seed = Color(0xFF176B45);
  static const background = Color(0xFFF7FBF8);
  static const onSurface = Color(0xFF17241C);
  static const onSurfaceVariant = Color(0xFF526157);
  static const darkBackground = Color(0xFF101713);
  static const darkSurface = Color(0xFF1B241E);
  static const darkOnSurface = Color(0xFFE4ECE5);
  static const darkOnSurfaceVariant = Color(0xFFB2C0B5);

  static const textTheme = TextTheme(
    displayLarge: TextStyle(fontSize: 60, fontWeight: FontWeight.w700),
    displayMedium: TextStyle(fontSize: 48, fontWeight: FontWeight.w700),
    displaySmall: TextStyle(fontSize: 38, fontWeight: FontWeight.w700),
    headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
    headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
    headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
    titleSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    bodyLarge: TextStyle(fontSize: 19, height: 1.4),
    bodyMedium: TextStyle(fontSize: 17, height: 1.4),
    bodySmall: TextStyle(fontSize: 15, height: 1.35),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    labelMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    labelSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ).copyWith(
          primary: seed,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFDCEFE2),
          onPrimaryContainer: const Color(0xFF17482F),
          surface: Colors.white,
          onSurface: onSurface,
          onSurfaceVariant: onSurfaceVariant,
          tertiary: const Color(0xFF438A61),
          tertiaryContainer: const Color(0xFFBDE0C6),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFDDE7DF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: seed, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
    );
  }

  static ThemeData get dark {
    const darkPrimary = Color(0xFF83D6A0);
    const darkOnPrimary = Color(0xFF0C2818);
    const darkPrimaryContainer = Color(0xFF234C35);
    const darkOnPrimaryContainer = Color(0xFFC7EED1);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ).copyWith(
          primary: darkPrimary,
          onPrimary: darkOnPrimary,
          primaryContainer: darkPrimaryContainer,
          onPrimaryContainer: darkOnPrimaryContainer,
          surface: darkSurface,
          onSurface: darkOnSurface,
          onSurfaceVariant: darkOnSurfaceVariant,
          tertiary: const Color(0xFF9AD5AA),
          tertiaryContainer: const Color(0xFF306842),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBackground,
      textTheme: textTheme,
      cardTheme: const CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF39473D)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkPrimary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
    );
  }
}

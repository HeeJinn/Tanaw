import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


/// Colors sampled from the Tanaw logo (assets/logo/logo.jpg).
class Brand {
  Brand._();

  static const green = Color(0xFF2D9347); // "TANAW" wordmark
  static const blue = Color(0xFF007FBC); // water swoosh
  static const lime = Color(0xFFA7CE27); // land swoosh

  /// The wordmark fades green to blue; hero surfaces use the same sweep.
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [green, blue],
  );

  static const logo = 'assets/logo/logo.jpg';
  static const emblem = 'assets/logo/emblem.jpg'; // logo without the wordmark
}

/// Material 3 styled toward M3 Expressive, seeded from the logo green, with
/// Google Sans Flex in emphasized weights and the larger expressive radii.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => build(Brightness.light);
  static ThemeData get darkTheme => build(Brightness.dark);

  /// Tests pass their own [font]: google_fonts can't download inside flutter test.
  static ThemeData build(
    Brightness brightness, {
    TextTheme Function(TextTheme) font = GoogleFonts.googleSansFlexTextTheme,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Brand.green,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
    );
    final base = ThemeData(colorScheme: scheme);
    final text = font(base.textTheme);

    return base.copyWith(
      textTheme: text.copyWith(
        displayMedium: text.displayMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1),
        displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
        headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
      ),
      chipTheme: const ChipThemeData(shape: StadiumBorder()),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: scheme.surfaceContainer,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );
  }
}

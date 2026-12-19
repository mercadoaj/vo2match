import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Stitch design tokens — burnt orange primary + teal secondary on warm surface.
class Vo2Colors {
  Vo2Colors._();

  static const cream = Color(0xFFFDF9F4); // light-surface / background
  static const creamDeep = Color(0xFFF7F3EE); // surface-container-low
  static const ink = Color(0xFF1C1C19); // on-surface
  static const inkSoft = Color(0xFF59413A); // on-surface-variant
  static const heart = Color(0xFF9B2F00); // primary (burnt orange)
  static const heartDeep = Color(0xFFC2410C); // primary-container
  static const mint = Color(0xFF006A63); // secondary / accent teal
  static const mintSoft = Color(0xFF99EFE5); // secondary-container
  static const surface = Color(0xFFFFFFFF); // surface-container-lowest
  static const surfaceMid = Color(0xFFF1EDE8); // surface-container
  static const line = Color(0xFFE1BFB5); // outline-variant
  static const outline = Color(0xFF8D7168);
  static const peach = Color(0xFFFFDBD0); // surface-variant
}

ThemeData buildVo2Theme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Vo2Colors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Vo2Colors.heart,
      primary: Vo2Colors.heart,
      onPrimary: Colors.white,
      secondary: Vo2Colors.mint,
      onSecondary: Colors.white,
      surface: Vo2Colors.cream,
      onSurface: Vo2Colors.ink,
      brightness: Brightness.light,
    ),
  );

  TextStyle display(TextStyle? s) => GoogleFonts.barlowCondensed(
        textStyle: s,
        color: Vo2Colors.ink,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      );
  TextStyle body(TextStyle? s, {FontWeight? weight}) => GoogleFonts.lexend(
        textStyle: s,
        color: Vo2Colors.ink,
        fontWeight: weight,
      );

  final textTheme = base.textTheme.copyWith(
    displayLarge: display(base.textTheme.displayLarge),
    displayMedium: display(base.textTheme.displayMedium),
    displaySmall: display(base.textTheme.displaySmall),
    headlineLarge: display(base.textTheme.headlineLarge),
    headlineMedium: display(base.textTheme.headlineMedium),
    headlineSmall: body(base.textTheme.headlineSmall, weight: FontWeight.w600),
    titleLarge: body(base.textTheme.titleLarge, weight: FontWeight.w600),
    titleMedium: body(base.textTheme.titleMedium, weight: FontWeight.w600),
    titleSmall: body(base.textTheme.titleSmall, weight: FontWeight.w600),
    bodyLarge: body(base.textTheme.bodyLarge),
    bodyMedium: body(base.textTheme.bodyMedium),
    bodySmall: body(base.textTheme.bodySmall),
    labelLarge: body(base.textTheme.labelLarge, weight: FontWeight.w600),
    labelMedium: body(base.textTheme.labelMedium, weight: FontWeight.w500),
    labelSmall: body(base.textTheme.labelSmall, weight: FontWeight.w500),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Vo2Colors.cream,
      foregroundColor: Vo2Colors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.barlowCondensed(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: Vo2Colors.heart,
        letterSpacing: 0.25,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Vo2Colors.creamDeep,
      selectedColor: Vo2Colors.mint,
      labelStyle: GoogleFonts.lexend(
        fontWeight: FontWeight.w500,
        fontSize: 12,
        color: Vo2Colors.ink,
      ),
      secondaryLabelStyle: GoogleFonts.lexend(
        fontWeight: FontWeight.w500,
        fontSize: 12,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: Vo2Colors.line),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Vo2Colors.cream,
      indicatorColor: Vo2Colors.peach.withValues(alpha: 0.55),
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.lexend(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? Vo2Colors.heart : Vo2Colors.inkSoft,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? Vo2Colors.heart : Vo2Colors.inkSoft,
          size: 24,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Vo2Colors.heart,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: GoogleFonts.lexend(fontWeight: FontWeight.w600, fontSize: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Vo2Colors.ink,
        side: const BorderSide(color: Vo2Colors.line, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: GoogleFonts.lexend(fontWeight: FontWeight.w600, fontSize: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Vo2Colors.creamDeep,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Vo2Colors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Vo2Colors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Vo2Colors.heart, width: 1.6),
      ),
      labelStyle: GoogleFonts.lexend(color: Vo2Colors.inkSoft, fontSize: 12),
      hintStyle: GoogleFonts.lexend(color: Vo2Colors.inkSoft, fontSize: 14),
    ),
    cardTheme: CardThemeData(
      color: Vo2Colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Vo2Colors.line),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Vo2Colors.line, thickness: 1),
  );
}

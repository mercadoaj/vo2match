import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Athletic brand tokens — deep charcoal + heart red (logo-aligned).
class Vo2Colors {
  Vo2Colors._();

  static const cream = Color(0xFFF7F3EC);
  static const creamDeep = Color(0xFFEDE6DA);
  static const ink = Color(0xFF1A1C1E);
  static const inkSoft = Color(0xFF3A3F45);
  static const heart = Color(0xFFE11D2E);
  static const heartDeep = Color(0xFFB40F1E);
  static const mint = Color(0xFF1F7A5C);
  static const surface = Color(0xFFFFFCF7);
  static const line = Color(0xFFD9D0C3);
}

ThemeData buildVo2Theme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Vo2Colors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Vo2Colors.heart,
      primary: Vo2Colors.heart,
      secondary: Vo2Colors.mint,
      surface: Vo2Colors.surface,
      brightness: Brightness.light,
    ),
  );

  TextStyle display(TextStyle? s) => GoogleFonts.bebasNeue(
        textStyle: s,
        color: Vo2Colors.ink,
        letterSpacing: 1.1,
      );
  TextStyle body(TextStyle? s, {FontWeight? weight}) => GoogleFonts.dmSans(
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
    headlineSmall: body(base.textTheme.headlineSmall, weight: FontWeight.w700),
    titleLarge: body(base.textTheme.titleLarge, weight: FontWeight.w700),
    titleMedium: body(base.textTheme.titleMedium, weight: FontWeight.w600),
    titleSmall: body(base.textTheme.titleSmall, weight: FontWeight.w600),
    bodyLarge: body(base.textTheme.bodyLarge),
    bodyMedium: body(base.textTheme.bodyMedium),
    bodySmall: body(base.textTheme.bodySmall),
    labelLarge: body(base.textTheme.labelLarge, weight: FontWeight.w700),
    labelMedium: body(base.textTheme.labelMedium, weight: FontWeight.w600),
    labelSmall: body(base.textTheme.labelSmall, weight: FontWeight.w600),
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Vo2Colors.cream,
      foregroundColor: Vo2Colors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.bebasNeue(
        fontSize: 28,
        color: Vo2Colors.ink,
        letterSpacing: 1.4,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Vo2Colors.creamDeep,
      selectedColor: Vo2Colors.heart,
      labelStyle: GoogleFonts.dmSans(
        fontWeight: FontWeight.w600,
        color: Vo2Colors.ink,
      ),
      secondaryLabelStyle: GoogleFonts.dmSans(
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: const BorderSide(color: Vo2Colors.line),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Vo2Colors.surface,
      indicatorColor: Vo2Colors.heart.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Vo2Colors.heart : Vo2Colors.inkSoft,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Vo2Colors.heart,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Vo2Colors.ink,
        side: const BorderSide(color: Vo2Colors.line, width: 1.4),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Vo2Colors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Vo2Colors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Vo2Colors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Vo2Colors.heart, width: 1.6),
      ),
    ),
  );
}

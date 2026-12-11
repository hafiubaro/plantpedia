import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/plant.dart';

/// Warna merek utama PlantPedia. Seluruh skema warna diturunkan dari sini.
const leaf = Color(0xFF006647);
const canopy = Color(0xFF07382C);
const sprout = Color(0xFFD4F471);
const sunlight = Color(0xFFFFD477);
const canopyText = Color(0xFFF7FFF4);
const canopyMuted = Color(0xFFDAF4DF);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(seedColor: leaf, brightness: brightness).copyWith(
    primary: dark ? const Color(0xFF77E7AE) : leaf,
    onPrimary: dark ? const Color(0xFF052C21) : Colors.white,
    primaryContainer: dark ? const Color(0xFF174C39) : const Color(0xFFCEEFDA),
    onPrimaryContainer:
        dark ? const Color(0xFFC5F8D8) : const Color(0xFF103B2C),
    secondary: dark ? sunlight : const Color(0xFF805300),
    onSecondary: dark ? const Color(0xFF382300) : Colors.white,
    secondaryContainer:
        dark ? const Color(0xFF604119) : const Color(0xFFFFE7A9),
    onSecondaryContainer:
        dark ? const Color(0xFFFFE3A3) : const Color(0xFF4A2D00),
    surface: dark ? const Color(0xFF111F19) : const Color(0xFFF2F6EC),
    surfaceContainerLowest: dark ? const Color(0xFF0C1712) : Colors.white,
    surfaceContainerLow:
        dark ? const Color(0xFF192B23) : const Color(0xFFF7FAF3),
    surfaceContainerHigh:
        dark ? const Color(0xFF263A30) : const Color(0xFFE1EEE2),
    onSurface: dark ? const Color(0xFFE9F7ED) : const Color(0xFF132D23),
    onSurfaceVariant: dark ? const Color(0xFFB7D2C3) : const Color(0xFF3D594C),
    outlineVariant: dark ? const Color(0xFF3D594B) : const Color(0xFFBECEC1),
  );
  final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      splashFactory: InkRipple.splashFactory);
  final text = base.textTheme;

  OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: canopy,
      foregroundColor: canopyText,
      iconTheme: const IconThemeData(color: canopyText),
      actionsIconTheme: const IconThemeData(color: canopyText),
      systemOverlayStyle: SystemUiOverlayStyle.light,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: canopyText,
      ),
    ),
    cardTheme: CardThemeData(
      color: dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor:
          dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: fieldBorder(scheme.outlineVariant),
      enabledBorder: fieldBorder(scheme.outlineVariant),
      focusedBorder: fieldBorder(scheme.primary, 2),
      errorBorder: fieldBorder(scheme.error),
      focusedErrorBorder: fieldBorder(scheme.error, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(color: scheme.primary),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: scheme.primaryContainer,
      backgroundColor: scheme.surfaceContainerLowest,
      side: BorderSide(color: scheme.outlineVariant),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: sprout,
      foregroundColor: canopy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
  );
}

/// Warna dan ikon kategori mengikuti mode terang/gelap.
extension PlantCategoryStyle on PlantCategory {
  bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  Color tintOf(BuildContext context) =>
      Color(_isDark(context) ? darkTint : tint);

  Color inkOf(BuildContext context) => Color(_isDark(context) ? darkInk : ink);

  Color get boldColor => switch (this) {
        PlantCategory.foliage => const Color(0xFF11684A),
        PlantCategory.flower => const Color(0xFF992C53),
        PlantCategory.food => const Color(0xFF8B4A0A),
        PlantCategory.succulent => const Color(0xFF096765),
        PlantCategory.herb => const Color(0xFF5D3D99),
      };

  Color get boldAccent => switch (this) {
        PlantCategory.foliage => sprout,
        PlantCategory.flower => const Color(0xFFFFB8CE),
        PlantCategory.food => sunlight,
        PlantCategory.succulent => const Color(0xFF9CEBE1),
        PlantCategory.herb => const Color(0xFFE0CDFF),
      };

  IconData get icon => switch (this) {
        PlantCategory.foliage => Icons.eco_outlined,
        PlantCategory.flower => Icons.local_florist_outlined,
        PlantCategory.food => Icons.grass_rounded,
        PlantCategory.succulent => Icons.spa_outlined,
        PlantCategory.herb => Icons.grass_outlined,
      };
}

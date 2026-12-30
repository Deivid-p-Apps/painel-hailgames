import 'package:material_ui/material_ui.dart';

/// Identidade visual Hail Games: preto premium + amarelo neon.
///
/// Estilo inspirado na referência enviada pelo dono (telas escuras, cards
/// com bordas sutis, rótulos em caixa alta e números grandes), adaptado à
/// identidade do blog. Não usa assets de terceiros.
abstract final class HgColors {
  static const bg = Color(0xFF0A0A0A);
  static const surface = Color(0xFF151515);
  static const surfaceAlt = Color(0xFF1D1D1D);
  static const border = Color(0xFF2A2A2A);
  static const textPrimary = Color(0xFFF6F6F6);
  static const textSecondary = Color(0xFFA0A0A0);
  static const neon = Color(0xFFFFE500);
  static const neonDim = Color(0xFF8A7E00);
  static const ok = Color(0xFF22C55E);
  static const warn = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
}

/// Rótulo de métrica em caixa alta com espaçamento (estilo "TOTAL REQUESTS").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        letterSpacing: 2.2,
        fontWeight: FontWeight.w600,
        color: color ?? HgColors.textSecondary,
      ),
    );
  }
}

ThemeData buildHgTheme() {
  final scheme = const ColorScheme.dark(
    primary: HgColors.neon,
    onPrimary: Colors.black,
    secondary: HgColors.neon,
    onSecondary: Colors.black,
    surface: HgColors.surface,
    onSurface: HgColors.textPrimary,
    error: HgColors.error,
    onError: Colors.white,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: HgColors.bg,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: HgColors.textPrimary,
      displayColor: HgColors.textPrimary,
    ),
    cardTheme: const CardThemeData(color: HgColors.surface, elevation: 0),
    dividerTheme: const DividerThemeData(color: HgColors.border, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HgColors.surfaceAlt,
      hintStyle: const TextStyle(color: HgColors.textSecondary),
      labelStyle: const TextStyle(color: HgColors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HgColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HgColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HgColors.neon, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HgColors.neon,
        foregroundColor: Colors.black,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: HgColors.textPrimary,
        side: const BorderSide(color: HgColors.border),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: HgColors.neon,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: HgColors.surfaceAlt,
      contentTextStyle: TextStyle(color: HgColors.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: HgColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: HgColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: HgColors.bg,
      indicatorColor: HgColors.neon.withValues(alpha: 0.18),
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: HgColors.textPrimary),
      ),
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, color: HgColors.textSecondary),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: HgColors.surfaceAlt,
      side: const BorderSide(color: HgColors.border),
      labelStyle: const TextStyle(color: HgColors.textPrimary, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      textStyle: TextStyle(color: HgColors.textPrimary),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(HgColors.textPrimary),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? HgColors.neon
            : HgColors.surfaceAlt,
      ),
    ),
  );
}

import 'package:flutter/material.dart';

/// Тёплые оранжевые оттенки фирменной палитры.
class AccentOption {
  final String name;
  final Color color;
  const AccentOption(this.name, this.color);
}

const accentOptions = [
  AccentOption('Апельсин', Color(0xFFC4550A)),
  AccentOption('Мандарин', Color(0xFFB8490A)),
  AccentOption('Корица', Color(0xFFAD4804)),
  AccentOption('Янтарь', Color(0xFFC04A18)),
  AccentOption('Абрикос', Color(0xFFB85216)),
];

// Светлая основа с оранжевым акцентом и тёплыми нейтральными поверхностями.
const Color bgColor = Color(0xFFFFFAF5);
const Color surfaceColor = Color(0xFFFFFFFF);
const Color surfaceHigh = Color(0xFFFFF0E2);

// Цвета статусов (стол, бронь, заказ).
const Color freeColor = Color(0xFF16845B);
const Color busyColor = Color(0xFFCC4236);
const Color reservedColor = Color(0xFFEA7B18);
const Color skyColor = Color(0xFF397DA8);

/// Градиент для заметных карточек на основе акцентного цвета.
LinearGradient accentGradient(Color accent) {
  final hsl = HSLColor.fromColor(accent);
  final shifted = hsl
      .withHue((hsl.hue + 28) % 360)
      .withLightness((hsl.lightness * 0.8).clamp(0.0, 1.0))
      .toColor();
  return LinearGradient(
    colors: [accent, shifted],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildTheme(Color accent) {
  final scheme = ColorScheme.light(
    primary: accent,
    onPrimary: Colors.white,
    secondary: accent,
    onSecondary: Colors.white,
    surface: surfaceColor,
    onSurface: const Color(0xFF29231F),
    surfaceContainer: surfaceColor,
    surfaceContainerHigh: surfaceHigh,
    surfaceContainerHighest: surfaceHigh,
    error: busyColor,
    onError: Colors.white,
    outline: const Color(0xFFE6D9CD),
  );

  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: bgColor,
    visualDensity: VisualDensity.standard,
    textTheme: ThemeData.light()
        .textTheme
        .apply(
          bodyColor: const Color(0xFF29231F),
          displayColor: const Color(0xFF29231F),
        )
        .copyWith(
          headlineLarge: const TextStyle(
            fontSize: 32,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
          headlineMedium: const TextStyle(
            fontSize: 26,
            height: 1.18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
          headlineSmall: const TextStyle(
            fontSize: 22,
            height: 1.22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
          titleLarge:
              const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          titleMedium:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.45),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
        ),
    iconTheme: const IconThemeData(color: Color(0xFF51463D)),
    cardTheme: CardThemeData(
      color: surfaceColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFF0E5DB)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: bgColor,
      foregroundColor: Color(0xFF29231F),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        color: Color(0xFF29231F),
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(const Color(0xFFE6D9CD)),
      enabledBorder: border(const Color(0xFFE6D9CD)),
      focusedBorder: border(accent, 1.6),
      errorBorder: border(busyColor),
      focusedErrorBorder: border(busyColor, 1.6),
      labelStyle: const TextStyle(color: Colors.black54),
      hintStyle: const TextStyle(color: Colors.black38),
      prefixIconColor: Colors.black54,
      suffixIconColor: Colors.black54,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: accent.withValues(alpha: 0.14),
      height: 76,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(
            fontSize: 12,
            color: Color(0xFF51463D),
            fontWeight: FontWeight.w600),
      ),
      iconTheme: WidgetStateProperty.all(
        const IconThemeData(color: Color(0xFF76695F)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceColor,
      selectedColor: accent,
      labelStyle: const TextStyle(color: Color(0xFF51463D)),
      secondaryLabelStyle: const TextStyle(color: Color(0xFF51463D)),
      checkmarkColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE6D9CD)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF51463D),
        side: const BorderSide(color: Color(0xFFE6D9CD)),
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: accent),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: Colors.white,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF29231F),
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surfaceColor,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: const TextStyle(
        color: Color(0xFF29231F),
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: const TextStyle(
        color: Colors.black54,
        fontSize: 14,
        height: 1.45,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: accent.withValues(alpha: 0.18),
      circularTrackColor: accent.withValues(alpha: 0.18),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: surfaceHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(color: Color(0xFF29231F), fontSize: 12),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFE6D9CD)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? accent
            : const Color(0xFFE6D9CD),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? accent : Colors.transparent,
      ),
      checkColor: WidgetStateProperty.all(Colors.white),
      side: const BorderSide(color: Colors.black54, width: 1.5),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: Color(0xFF51463D),
      textColor: Color(0xFF29231F),
    ),
  );
}

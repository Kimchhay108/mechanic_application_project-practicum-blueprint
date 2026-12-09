import 'package:flutter/material.dart';

class MotoCareColors {
  static const Color primary = Color(0xFF2E44E6);
  static const Color primarySoft = Color(0xFF1C254D);
  static const Color primaryHighlight = Color(0xFF738AFF);
  static const Color secondary = Color(0xFF8E92A4);

  static const Color background = Color(0xFF14151C);
  static const Color surface = Color(0xFF1C1E28);
  static const Color inputBg = Color(0xFF0A0B0F);
  static const Color border = Color(0xFF2A2D3A);

  static const Color ink = Color(0xFFFFFFFF);
  static const Color slate = Color(0xFF8E92A4);
  static const Color muted = Color(0xFF5C6070);
  static const Color navySoft = primarySoft;

  static const Color successBg = Color(0xFF102820);
  static const Color successText = Color(0xFF34D399);
  static const Color successBar = Color(0xFF10B981);

  static const Color warningBg = Color(0xFF2B2112);
  static const Color warningText = Color(0xFFFBBF24);
  static const Color warningBar = Color(0xFFF59E0B);

  static const Color errorBg = Color(0xFF2C161B);
  static const Color errorText = Color(0xFFF87171);
  static const Color errorBar = Color(0xFFEF4444);
  static const Color errorBorder = Color(0xFF5C232A);
}

class MotoCareTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: MotoCareColors.background,
        canvasColor: MotoCareColors.surface,
        colorScheme: const ColorScheme.dark(
          primary: MotoCareColors.primary,
          onPrimary: Colors.white,
          secondary: MotoCareColors.primaryHighlight,
          onSecondary: Colors.white,
          surface: MotoCareColors.surface,
          onSurface: MotoCareColors.ink,
          outline: MotoCareColors.border,
          error: MotoCareColors.errorBar,
          onError: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: MotoCareColors.background,
          foregroundColor: MotoCareColors.ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: MotoCareColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: MotoCareColors.border),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: MotoCareColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: MotoCareColors.inputBg,
          hintStyle: const TextStyle(color: MotoCareColors.muted),
          labelStyle: const TextStyle(color: MotoCareColors.slate),
          prefixIconColor: MotoCareColors.slate,
          suffixStyle: const TextStyle(color: MotoCareColors.slate),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MotoCareColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MotoCareColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: MotoCareColors.primary, width: 1.5),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: MotoCareColors.surface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: MotoCareColors.primarySoft,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? MotoCareColors.primaryHighlight
                  : MotoCareColors.slate,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected
                  ? MotoCareColors.primaryHighlight
                  : MotoCareColors.slate,
            );
          }),
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return MotoCareColors.primary;
              }
              return MotoCareColors.inputBg;
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.white;
              }
              return MotoCareColors.slate;
            }),
            side: const WidgetStatePropertyAll(
              BorderSide(color: MotoCareColors.border),
            ),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: MotoCareColors.inputBg,
          selectedColor: MotoCareColors.primarySoft,
          checkmarkColor: MotoCareColors.primaryHighlight,
          side: const BorderSide(color: MotoCareColors.border),
          labelStyle: const TextStyle(color: MotoCareColors.ink, fontSize: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: MotoCareColors.surface,
          contentTextStyle: const TextStyle(color: MotoCareColors.ink),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: MotoCareColors.border),
          ),
        ),
      );
}

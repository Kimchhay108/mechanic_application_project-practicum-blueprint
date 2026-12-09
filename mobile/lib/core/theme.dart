import 'package:flutter/material.dart';

class MotoCareColors {
  static const Color primary = Color(0xFF1E3A8A);
  static const Color secondary = Color(0xFF475569);
  static const Color background = Color(0xFFF8F9FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111827);
  static const Color slate = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);
  static const Color navySoft = Color(0xFFEFF6FF);

  static const Color successBg = Color(0xFFECFDF5);
  static const Color successText = Color(0xFF065F46);
  static const Color successBar = Color(0xFF10B981);

  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningText = Color(0xFF92400E);
  static const Color warningBar = Color(0xFFF59E0B);

  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color errorText = Color(0xFF991B1B);
  static const Color errorBar = Color(0xFFDC2626);
}

class MotoCareTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: MotoCareColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: MotoCareColors.primary,
          primary: MotoCareColors.primary,
          secondary: MotoCareColors.secondary,
          surface: MotoCareColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: MotoCareColors.background,
          foregroundColor: MotoCareColors.ink,
          elevation: 0,
          centerTitle: false,
        ),
      );
}

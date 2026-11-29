import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFFF6F7F7);
  static const ink = Color(0xFF141918);
  static const mute = Color(0xFF5D6B68);
  static const line = Color(0xFFE1E5E4);
  static const lineStrong = Color(0xFFC8D0CE);
  static const slot = Color(0xFFEAEFEE);
  static const teal = Color(0xFF0E7C7B);
  static const tealDark = Color(0xFF095857);
  static const tealSoft = Color(0xFFE6F4F3);
  static const tealSoftLine = Color(0xFFC2E3E0);
  static const orange = Color(0xFFFF7A2F);
  static const orangeSoft = Color(0xFFFFEFE6);
  static const danger = Color(0xFFD63B3B);
  static const onDarkMute = Color(0xFFB7D2D1);
}

class AppText {
  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = AppColors.ink,
    double? height,
    double? spacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.teal,
          primary: AppColors.teal,
          surface: Colors.white,
        ),
      );
}

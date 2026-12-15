import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const background = Color(0xFFF9F3E8);
  static const card = Color(0xFFFFFCF5);
  static const beige = Color(0xFFF3EBDF);
  static const border = Color(0xFFE8DCC8);
  static const gold = Color(0xFFC9A04A);
  static const goldLight = Color(0xFFE8C474);
  static const goldDark = Color(0xFFA87C2C);
  static const ink = Color(0xFF1B1511);
  static const muted = Color(0xFF7D7264);
  static const success = Color(0xFF2F7D4F);
  static const danger = Color(0xFFC45A48);

  static const goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [goldLight, goldDark],
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.gold).copyWith(
        primary: AppColors.goldDark,
        surface: AppColors.card,
        onSurface: AppColors.ink,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );
    return base.copyWith(
      textTheme: GoogleFonts.figtreeTextTheme(base.textTheme)
          .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: GoogleFonts.figtree(
            fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
    );
  }
}

class Responsive {
  Responsive._();

  static bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= 900;
  static double pagePadding(BuildContext c) =>
      MediaQuery.sizeOf(c).width < 600 ? 20 : 32;
}
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Modern serene Islamic visual identity
  static const Color primaryGreen = Color(0xFF0F4C3A);
  static const Color primaryGreenDark = Color(0xFF093226);
  static const Color primaryGreenLight = Color(0xFF1F6E56);
  static const Color accentGold = Color(0xFFC59B43);
  static const Color accentGoldSoft = Color(0xFFF3E9D2);
  static const Color scaffoldBg = Color(0xFFF6F7F5);
  static const Color cardBg = Colors.white;
  static const Color textPrimary = Color(0xFF1A2420);
  static const Color textSecondary = Color(0xFF5D6B65);
  static const Color dividerColor = Color(0xFFE3E8E5);

  // Quran Map semantic colors
  static const Color mapMastered = Color(0xFF1E8E5A); // أخضر: حفظ متقن
  static const Color mapConsolidation = Color(0xFFE6A817); // أصفر: يحتاج تثبيت
  static const Color mapInProgress = Color(0xFF2B7BBB); // أزرق: حفظ جارٍ
  static const Color mapNotStarted = Color(0xFFB5BEC2); // رمادي: لم يبدأ بعد
  static const Color mapNeedsReview = Color(0xFFD64545); // أحمر: مراجعة مكثفة

  // Status colors
  static const Color success = Color(0xFF1E8E5A);
  static const Color warning = Color(0xFFD98A16);
  static const Color danger = Color(0xFFC93B3B);
  static const Color info = Color(0xFF246FA8);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      primary: primaryGreen,
      secondary: accentGold,
      surface: cardBg,
      error: danger,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: 'Cairo',
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: dividerColor, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: primaryGreen, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryGreen, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger),
        ),
        labelStyle: const TextStyle(
          fontFamily: 'Cairo',
          color: textSecondary,
          fontSize: 14,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryGreen,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFECF2EF),
        selectedColor: primaryGreen,
        labelStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5),
      ),
    );
  }

  static Color masteryColor(String status) {
    switch (status) {
      case 'mastered':
        return mapMastered;
      case 'needs_consolidation':
        return mapConsolidation;
      case 'in_progress':
        return mapInProgress;
      case 'needs_review':
        return mapNeedsReview;
      case 'not_started':
      default:
        return mapNotStarted;
    }
  }
}

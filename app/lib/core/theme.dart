import 'package:flutter/material.dart';

/* ==========================================================================
   DC BIND TOOL · theme
   dark glassmorphism palette shared by every screen
   ========================================================================== */

class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF060912);
  static const Color bg2 = Color(0xFF0A0E1C);
  static const Color surface = Color(0xFF141A2C);
  static const Color primary = Color(0xFF7C6CFF);
  static const Color primaryDeep = Color(0xFF5B4BE0);
  static const Color cyan = Color(0xFF37D6F5);
  static const Color magenta = Color(0xFFE256C4);
  static const Color ok = Color(0xFF3DDC97);
  static const Color warn = Color(0xFFF5B544);
  static const Color err = Color(0xFFFF5C7A);
  static const Color text = Color(0xFFE9EDFB);
  static const Color muted = Color(0xFF8C94AE);
  static const Color hairline = Color(0x1FFFFFFF);
}

/// tone strings come from the site's TOOLS_META (cyan / violet / magenta / ok / warn)
Color toneColor(String tone) {
  switch (tone) {
    case 'cyan':
      return AppColors.cyan;
    case 'violet':
      return AppColors.primary;
    case 'magenta':
      return AppColors.magenta;
    case 'ok':
      return AppColors.ok;
    case 'warn':
      return AppColors.warn;
    default:
      return AppColors.muted;
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.cyan,
        surface: AppColors.surface,
        error: AppColors.err,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: AppColors.text,
        onError: Colors.white,
      ),
      textTheme: base.textTheme
          .apply(bodyColor: AppColors.text, displayColor: AppColors.text)
          .copyWith(
            headlineMedium: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.text),
            titleLarge: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: AppColors.text),
            titleMedium: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.text),
            bodyMedium: const TextStyle(
                fontSize: 14, height: 1.5, color: AppColors.text),
            bodySmall: const TextStyle(
                fontSize: 12.5, height: 1.45, color: AppColors.muted),
            labelSmall: const TextStyle(
                fontSize: 11,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
                color: AppColors.muted),
          ),
      iconTheme: const IconThemeData(color: AppColors.text, size: 20),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        hintStyle: const TextStyle(color: Color(0xFF6E7690), fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        floatingLabelStyle: const TextStyle(color: AppColors.primary),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.10)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.err, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.err, width: 1.4),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: Color(0xFF171C30),
        contentTextStyle:
            TextStyle(color: AppColors.text, fontSize: 13.5, height: 1.4),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(0.08),
        thickness: 1,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Color(0xFF0A0E1B),
        elevation: 0,
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppColors.muted,
        collapsedIconColor: AppColors.muted,
        textColor: AppColors.text,
        collapsedTextColor: AppColors.text,
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
        tilePadding: EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: EdgeInsets.only(bottom: 12),
      ),
    );
  }
}

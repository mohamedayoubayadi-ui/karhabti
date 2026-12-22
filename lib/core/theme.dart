import 'package:flutter/material.dart';

/// Palette de la charte graphique (CR4).
class AppColors {
  static const teal = Color(0xFF1F6F78);
  static const orange = Color(0xFFF28C28);
  static const red = Color(0xFFD44646);
  static const green = Color(0xFF23824F);
  static const slate = Color(0xFF5B6577);
  static const night = Color(0xFF1B1F2A);
  static const background = Color(0xFFF2F4F7);
  static const border = Color(0xFFD9DDE3);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.teal,
    primary: AppColors.teal,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.night,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
  );
}

/// Style commun des champs de saisie.
InputDecoration champ(String label, {String? suffix}) => InputDecoration(
      labelText: label,
      suffixText: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );

import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,

    // 🔹 Background for Scaffold
    scaffoldBackgroundColor: const Color(0xFFFDF6EC), // Soft cream

    // 🔹 Primary color used across widgets
    primaryColor: const Color(0xFFEF8F45), // Warm orange

    // 🔹 AppBar style
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFEF8F45),
      elevation: 2,
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      centerTitle: true,
    ),

    // 🔹 Default text styles
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 16, color: Color(0xFF3E4A59)), // Dark slate
      bodyMedium: TextStyle(fontSize: 14, color: Color(0xFF5A6B7A)), // Muted blue-gray
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Color(0xFFEF8F45),
      ),
    ),

    // 🔹 Buttons
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFEF8F45),
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    ),

    // 🔹 TextFields / Dropdowns
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF7F7F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      hintStyle: const TextStyle(color: Color(0xFFB0B0B0)),
      labelStyle: const TextStyle(color: Color(0xFFEF8F45)),
      prefixIconColor: const Color(0xFFEF8F45),
    ),

    // 🔹 SnackBars
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Color(0xFFEF8F45),
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),

    // 🔹 Floating Action Buttons
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFFEF8F45),
      foregroundColor: Colors.white,
      shape: CircleBorder(),
    ),
  );
}
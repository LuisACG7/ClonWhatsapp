import 'package:flutter/material.dart';

class LinceTheme {
  // Colores Oficiales del TecNM Celaya (Verde y Dorado)
  static const Color linceVerde = Color(0xFF1B4D3E);
  static const Color linceDorado = Color(0xFFB89047);
  static const Color fondoGris = Color(0xFFF4F6F4);

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: linceVerde,
      scaffoldBackgroundColor: fondoGris,
      colorScheme: const ColorScheme.light(
        primary: linceVerde,
        secondary: linceDorado,
        background: fondoGris,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: linceVerde,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: linceVerde,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
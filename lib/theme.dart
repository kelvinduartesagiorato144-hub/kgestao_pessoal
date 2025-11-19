// lib/theme.dart
import 'package:flutter/material.dart';

class AppTheme {
  // --------------------
  // 🎨 Cores fixas
  // --------------------
  static const Color primaryBlue = Color(0xFF0080FF);
  static const Color accent = Color(0xFF8B5CF6);
  static const Color darkBackground = Color(0xFFFFFFFF);
  static const Color secondarySurface = Color(0xFFF5F5F5);
  static const Color lightText = Color(0xFF1E1E1E);

  // --------------------
  // 🎨 Cores mutáveis (usadas nas telas)
  // --------------------
  static Color corFundo = darkBackground;
  static Color corCartao = secondarySurface;
  static Color corTexto = lightText;

  // --------------------
  // 🎨 THEMEData principal
  // --------------------
  static ThemeData theme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: corFundo,
    primaryColor: primaryBlue,
    colorScheme: const ColorScheme.light(
      primary: primaryBlue,
      secondary: accent,
      surface: secondarySurface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: lightText,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryBlue,
      foregroundColor: Colors.white,
      elevation: 4,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      centerTitle: true,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: lightText, fontSize: 16),
      bodyMedium: TextStyle(color: lightText, fontSize: 14),
      titleLarge: TextStyle(
        color: lightText,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shadowColor: Colors.black26,
        elevation: 3,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: corCartao,
      hintStyle: TextStyle(color: corTexto.withOpacity(0.5)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: primaryBlue.withOpacity(0.4)),
        borderRadius: const BorderRadius.all(Radius.circular(10)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: primaryBlue, width: 2.0),
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      labelStyle: TextStyle(color: corTexto),
    ),
    cardColor: corCartao,
    dividerColor: Colors.grey.withOpacity(0.3),
    iconTheme: const IconThemeData(color: primaryBlue),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryBlue,
      foregroundColor: Colors.white,
    ),
  );

  // --------------------
  // 🎨 Seletor simples para trocar as cores
  // --------------------
  static Future<void> mostrarSeletorDeCores(BuildContext context) async {
    final novoFundo =
        corFundo == Colors.white ? const Color(0xFFF8F9FB) : Colors.white;

    corFundo = novoFundo;

    corCartao = corFundo.computeLuminance() > 0.5
        ? const Color(0xFFF5F5F5)
        : Colors.grey.shade900;

    corTexto = corFundo.computeLuminance() > 0.5
        ? const Color(0xFF1E1E1E)
        : Colors.white;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Tema temporário aplicado — reinicie a tela')),
    );
  }
}

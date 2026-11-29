import 'package:flutter/material.dart';

class AppStyles {
  // Escala de azules de Hemeroteca FC
  static const Color navyDark = Color(0xFF0A2540);
  static const Color royalBlue = Color(0xFF1565C0);
  static const Color cobaltAccent = Color(0xFF1E88E5);
  static const Color primaryLight = Color(0xFF42A5F5);
  static const Color skyTint = Color(0xFFE3F2FD);
  static const Color iceSurface = Color(0xFFF4F8FC);
  static const Color borderBlue = Color(0xFFD6E4F0);

  // Estilos reutilizables
  static const TextStyle subtitleStyle = TextStyle(
    fontSize: 13,
    color: Color(0xFF4A6572),
  );

  static const TextStyle cardTitleStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: navyDark,
  );

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: royalBlue,
      primary: royalBlue,
      onPrimary: Colors.white,
      primaryContainer: skyTint,
      onPrimaryContainer: navyDark,
      secondary: cobaltAccent,
      onSecondary: Colors.white,
      surface: iceSurface,
      onSurface: navyDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: iceSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: navyDark,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderBlue),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: royalBlue,
        backgroundColor: skyTint,
        labelStyle: const TextStyle(fontWeight: FontWeight.w500),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
// Concentro la paleta azul, los estilos de texto y los bordes de la app para mantener coherencia visual en toda la interfaz.

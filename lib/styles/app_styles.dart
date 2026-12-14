import 'package:flutter/material.dart';

class AppStyles {
  // Escala de azul cielo y azules claros de Hemeroteca FC
  static const Color skyBackground = Color(0xFFEAF3FF);
  static const Color skyBar = Color(0xFFDCEBFF);
  static const Color skyCard = Color(0xFFF4F9FF);
  static const Color skyTint = Color(0xFFE3F2FD);
  static const Color iceSurface = Color(0xFFF4F8FC);
  static const Color borderBlue = Color(0xFF93C5FD);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color cobaltAccent = Color(0xFF3B82F6);
  static const Color royalBlue = Color(0xFF2563EB);
  static const Color skyInk = Color(0xFF0F2942);
  static const Color skyMuted = Color(0xFF2B4C6F);

  // Alias por si algún archivo antiguo referencia navyDark
  static const Color navyDark = skyInk;

  // Estilos reutilizables
  static const TextStyle subtitleStyle = TextStyle(
    fontSize: 13,
    color: skyMuted,
  );

  static const TextStyle cardTitleStyle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: skyInk,
  );

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryLight,
      brightness: Brightness.light,
      primary: royalBlue,
      onPrimary: Colors.white,
      primaryContainer: skyBar,
      onPrimaryContainer: skyInk,
      secondary: cobaltAccent,
      onSecondary: Colors.white,
      surface: skyBackground,
      onSurface: skyInk,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: skyBackground,
      canvasColor: skyBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: royalBlue,
        foregroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: skyCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderBlue),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: royalBlue,
        backgroundColor: skyBar,
        labelStyle: const TextStyle(color: skyInk, fontWeight: FontWeight.w500),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

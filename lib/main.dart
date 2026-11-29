import 'package:flutter/material.dart';

import 'screens/home_shell_screen.dart';
import 'styles/app_styles.dart';

void main() {
  runApp(const HemerotecaApp());
}

class HemerotecaApp extends StatelessWidget {
  const HemerotecaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hemeroteca FC',
      debugShowCheckedModeBanner: false,
      theme: AppStyles.lightTheme,
      home: const HomeShellScreen(),
    );
  }
}
// Configuro el tema general de la aplicación y arranco la shell principal de Hemeroteca FC.

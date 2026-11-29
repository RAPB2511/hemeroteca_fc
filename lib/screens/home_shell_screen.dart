import 'package:flutter/material.dart';

import '../services/favorites_services.dart';
import '../styles/app_styles.dart';
import 'countries_screen.dart';
import 'favorites_screen.dart';
import 'quiz_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    CountriesScreen(),
    FavoritesScreen(),
    QuizScreen(),
  ];

  @override
  void initState() {
    super.initState();
    FavoritesService.instance.loadFavorites();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6FAFF),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFFDCEEFF),
        indicatorColor: const Color(0xFFB7DFFF),
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: AppStyles.navyDark),
            selectedIcon: Icon(Icons.home, color: AppStyles.royalBlue),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border, color: AppStyles.navyDark),
            selectedIcon: Icon(Icons.favorite, color: AppStyles.royalBlue),
            label: 'Favoritos',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined, color: AppStyles.navyDark),
            selectedIcon: Icon(Icons.quiz, color: AppStyles.royalBlue),
            label: 'Quiz',
          ),
        ],
      ),
    );
  }
}
// Estructuro la navegación principal con barra inferior para cambiar entre la vista de partidos/exploración, favoritos y la sección de quiz.
// Separo el listado de partidos y el detalle del encuentro para mantener cada pantalla enfocada y por debajo del límite de líneas de modularización.

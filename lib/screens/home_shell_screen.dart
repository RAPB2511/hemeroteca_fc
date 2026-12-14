import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../widgets/app_drawer.dart';
import 'countries_screen.dart';
import 'favorites_screen.dart';
import 'quiz_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  static final GlobalKey<ScaffoldState> scaffoldKey =
      GlobalKey<ScaffoldState>();

  static final GlobalKey<CountriesScreenState> countriesKey =
      GlobalKey<CountriesScreenState>();

  static final GlobalKey<FavoritesScreenState> favoritesKey =
      GlobalKey<FavoritesScreenState>();

  static _HomeShellScreenState? _activeState;

  static void openDrawer() {
    final state = scaffoldKey.currentState;
    if (state == null) return;
    if (state.hasDrawer) {
      state.openDrawer();
    } else if (state.hasEndDrawer) {
      state.openEndDrawer();
    }
  }

  static void selectTab(BuildContext context, int index) {
    final shellState =
        _activeState ??
        context.findAncestorStateOfType<_HomeShellScreenState>();
    if (shellState != null) {
      shellState.setIndex(index);
    }
  }

  static void goToTabFromOutside(BuildContext context, int index) {
    final shellState = _activeState;
    if (shellState != null && shellState.mounted) {
      shellState.setIndex(index);
      Navigator.of(
        context,
        rootNavigator: true,
      ).popUntil((route) => route.isFirst);
      return;
    }

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => HomeShellScreen(initialIndex: index),
      ),
      (route) => false,
    );
  }

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  late int _currentIndex;

  static const Color _skyBg = Color(0xFFEAF3FF);
  static const Color _skyBar = Color(0xFFDCEBFF);
  static const Color _skyActive = Color(0xFF2563EB);
  static const Color _skyInk = Color(0xFF0F2942);

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    HomeShellScreen._activeState = this;
  }

  @override
  void dispose() {
    if (HomeShellScreen._activeState == this) {
      HomeShellScreen._activeState = null;
    }
    super.dispose();
  }

  void _resetInactiveTabs(int activeIndex) {
    if (activeIndex != 0) {
      HomeShellScreen.countriesKey.currentState?.resetTabState();
    }
    if (activeIndex != 1) {
      HomeShellScreen.favoritesKey.currentState?.resetTabState();
    }
  }

  void setIndex(int index) {
    if (!mounted) return;
    _resetInactiveTabs(index);
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      key: HomeShellScreen.scaffoldKey,
      backgroundColor: _skyBg,
      drawer: AppDrawer(onOpenQuiz: () => setIndex(2)),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CountriesScreen(key: HomeShellScreen.countriesKey),
          FavoritesScreen(key: HomeShellScreen.favoritesKey),
          const QuizScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 68,
          backgroundColor: _skyBar,
          indicatorColor: _skyActive,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              color: _skyInk,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 12,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              size: 24,
              color: selected ? Colors.white : _skyInk,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: setIndex,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border),
              selectedIcon: const Icon(Icons.favorite),
              label: l.navFavorites,
            ),
            NavigationDestination(
              icon: const Icon(Icons.quiz_outlined),
              selectedIcon: const Icon(Icons.quiz),
              label: l.navQuiz,
            ),
          ],
        ),
      ),
    );
  }
}

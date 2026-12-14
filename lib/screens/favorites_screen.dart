import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/favorites_services.dart';
import '../services/match_push_service.dart';
import '../styles/app_styles.dart';
import 'home_shell_screen.dart';

enum _FavFilter { all, competitions, team }

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => FavoritesScreenState();
}

class FavoritesScreenState extends State<FavoritesScreen> {
  _FavFilter _selectedFilter = _FavFilter.all;

  void resetTabState() {
    if (!mounted) return;
    if (_selectedFilter != _FavFilter.all) {
      setState(() => _selectedFilter = _FavFilter.all);
    }
  }

  @override
  void initState() {
    super.initState();
    FavoritesService.instance.addListener(_onFavoritesChanged);
    _loadFavoritesSafe();
  }

  @override
  void dispose() {
    FavoritesService.instance.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  Future<void> _loadFavoritesSafe() async {
    try {
      await FavoritesService.instance.loadFavorites();
    } catch (e) {
      debugPrint('Error cargando favoritos en FavoritesScreen: $e');
    }
  }

  void _onFavoritesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _onToggleFavorite(FavoriteItem item) async {
    final favService = FavoritesService.instance;
    final willBeFavorite = !favService.isFavorite(
      item.type,
      item.id,
      title: item.title,
    );
    await favService.toggleFavorite(item);
    await MatchPushService.instance.setFavoriteSubscription(
      item: item,
      subscribe: willBeFavorite,
    );
  }

  List<FavoriteItem> _itemsForFilter() {
    final service = FavoritesService.instance;
    switch (_selectedFilter) {
      case _FavFilter.all:
        return service.items;
      case _FavFilter.competitions:
        return service.byCompetitions();
      case _FavFilter.team:
        return service.byType(FavoriteType.team);
    }
  }

  Widget _fallbackLeading(FavoriteItem item) {
    final iconData = item.type == FavoriteType.team
        ? Icons.shield_outlined
        : Icons.emoji_events_outlined;

    return CircleAvatar(
      radius: 20,
      backgroundColor: AppStyles.skyTint,
      child: Icon(iconData, color: AppStyles.royalBlue, size: 20),
    );
  }

  Widget _buildItemLeading(FavoriteItem item) {
    final url = (item.logoUrl ?? '').trim();
    if (url.isEmpty) {
      return _fallbackLeading(item);
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: Image.network(
        url,
        width: 40,
        height: 40,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _fallbackLeading(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = _itemsForFilter();

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          tooltip: 'Abrir menú',
          onPressed: HomeShellScreen.openDrawer,
        ),
        title: Text(l.navFavorites),
      ),
      body: Column(
        children: [
          _buildFilterChips(context, items.length),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      l.favoritesEmpty,
                      style: const TextStyle(
                        color: AppStyles.navyDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Card(
                        color: const Color(0xFFF4F9FF),
                        child: ListTile(
                          leading: _buildItemLeading(item),
                          title: Text(
                            item.title,
                            style: const TextStyle(
                              color: AppStyles.navyDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle:
                              item.subtitle != null && item.subtitle!.isNotEmpty
                                  ? Text(
                                      item.subtitle!,
                                      style: AppStyles.subtitleStyle,
                                    )
                                  : null,
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.favorite,
                              color: AppStyles.royalBlue,
                            ),
                            onPressed: () => _onToggleFavorite(item),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chipLabel(String text, bool selected) {
    return Text(
      text,
      style: TextStyle(
        color: selected ? Colors.white : AppStyles.navyDark,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, int totalCount) {
    final l = AppLocalizations.of(context);

    return Container(
      color: const Color(0xFFEAF3FF),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ChoiceChip(
              label: _chipLabel(
                l.filterAll(totalCount),
                _selectedFilter == _FavFilter.all,
              ),
              selected: _selectedFilter == _FavFilter.all,
              selectedColor: AppStyles.royalBlue,
              backgroundColor: const Color(0xFFF4F9FF),
              checkmarkColor: Colors.white,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.all),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: _chipLabel(
                'Competiciones',
                _selectedFilter == _FavFilter.competitions,
              ),
              selected: _selectedFilter == _FavFilter.competitions,
              selectedColor: AppStyles.royalBlue,
              backgroundColor: const Color(0xFFF4F9FF),
              checkmarkColor: Colors.white,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.competitions),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: _chipLabel('Equipos', _selectedFilter == _FavFilter.team),
              selected: _selectedFilter == _FavFilter.team,
              selectedColor: AppStyles.royalBlue,
              backgroundColor: const Color(0xFFF4F9FF),
              checkmarkColor: Colors.white,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.team),
            ),
          ],
        ),
      ),
    );
  }
}

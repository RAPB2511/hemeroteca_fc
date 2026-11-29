import 'package:flutter/material.dart';

import '../services/favorites_services.dart';
import '../styles/app_styles.dart';

// Listo los elementos guardados con filtros por tipo, escucho cambios en tiempo real y muestro un aviso breve cuando está vacío.
enum _FavFilter { all, league, competition, team }

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

// Suscribo la pantalla a FavoritesService para refrescar automáticamente la lista cuando cambia algún favorito desde cualquier otra vista.
class _FavoritesScreenState extends State<FavoritesScreen> {
  _FavFilter _selectedFilter = _FavFilter.all;

  @override
  void initState() {
    super.initState();
    FavoritesService.instance.addListener(_onFavoritesChanged);
    FavoritesService.instance.loadFavorites();
  }

  @override
  void dispose() {
    FavoritesService.instance.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<FavoriteItem> _itemsForFilter() {
    final service = FavoritesService.instance;
    switch (_selectedFilter) {
      case _FavFilter.all:
        return service.items;
      case _FavFilter.league:
        return service.byType(FavoriteType.league);
      case _FavFilter.competition:
        return service.byType(FavoriteType.competition);
      case _FavFilter.team:
        return service.byType(FavoriteType.team);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _itemsForFilter();

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(title: const Text('Favoritos')),
      body: Column(
        children: [
          _buildFilterChips(items.length),
          Expanded(
            // Muestro un mensaje breve y directo cuando no hay favoritos en el filtro activo para mantener la pantalla limpia.
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'Todavía no tienes favoritos.',
                      style: AppStyles.subtitleStyle,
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
                          title: Text(item.title),
                          subtitle:
                              item.subtitle != null && item.subtitle!.isNotEmpty
                              ? Text(item.subtitle!)
                              : null,
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.favorite,
                              color: AppStyles.royalBlue,
                            ),
                            onPressed: () =>
                                FavoritesService.instance.toggleFavorite(item),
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

  // Implemento filtros por tipo de favorito y un contador visible para navegar rápido entre lo guardado sin saturar la interfaz.
  Widget _buildFilterChips(int totalCount) {
    return Container(
      color: const Color(0xFFDCEBFF),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ChoiceChip(
              label: Text('Todos ($totalCount)'),
              selected: _selectedFilter == _FavFilter.all,
              selectedColor: AppStyles.royalBlue,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.all),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Liga'),
              selected: _selectedFilter == _FavFilter.league,
              selectedColor: AppStyles.royalBlue,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.league),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Competición'),
              selected: _selectedFilter == _FavFilter.competition,
              selectedColor: AppStyles.royalBlue,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.competition),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Equipo'),
              selected: _selectedFilter == _FavFilter.team,
              selectedColor: AppStyles.royalBlue,
              onSelected: (_) =>
                  setState(() => _selectedFilter = _FavFilter.team),
            ),
          ],
        ),
      ),
    );
  }
}

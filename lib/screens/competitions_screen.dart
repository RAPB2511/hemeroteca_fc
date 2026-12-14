import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../services/favorites_services.dart';
import '../services/football_api_service.dart';
import '../services/match_push_service.dart';
import '../styles/app_styles.dart';
import 'league_matches_screen.dart';

class CompetitionsScreen extends StatefulWidget {
  const CompetitionsScreen({
    super.key,
    required this.country,
    this.apiService,
    this.selectedDate,
  });

  final CountryGroup country;
  final FootballApiService? apiService;
  final String? selectedDate;

  @override
  State<CompetitionsScreen> createState() => _CompetitionsScreenState();
}

class _CompetitionsScreenState extends State<CompetitionsScreen> {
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

  String _resolveCompetitionId(CompetitionInfo comp) {
    final rawSlug = comp.slug.trim();
    if (rawSlug.isNotEmpty) {
      return rawSlug;
    }
    final normalized = '${widget.country.name}_${comp.name}'
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return normalized.isNotEmpty ? 'comp_$normalized' : 'comp_unknown';
  }

  FavoriteItem _buildCompetitionFavoriteItem(CompetitionInfo comp) {
    final cleanLogo = (comp.logo ?? '').trim();
    final cleanCountry = widget.country.name.trim();

    return FavoriteItem(
      id: _resolveCompetitionId(comp),
      type: FavoriteType.competition,
      title: comp.name,
      subtitle: cleanCountry.isNotEmpty ? cleanCountry : null,
      slug: comp.slug,
      logoUrl: cleanLogo.isNotEmpty ? cleanLogo : null,
    );
  }

  Future<void> _onToggleFavorite(CompetitionInfo comp) async {
    final favService = FavoritesService.instance;
    final item = _buildCompetitionFavoriteItem(comp);
    final willBeFavorite = !favService.isFavorite(item.type, item.id);
    await favService.toggleFavorite(item);
    await MatchPushService.instance.setFavoriteSubscription(
      item: item,
      subscribe: willBeFavorite,
    );
  }

  Widget _buildLeagueLogo(String? logoUrl) {
    final trimmed = (logoUrl ?? '').trim();
    if (trimmed.isEmpty) {
      return const CircleAvatar(
        radius: 20,
        child: Icon(Icons.emoji_events, size: 22),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.network(
        trimmed,
        width: 40,
        height: 40,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const CircleAvatar(
          radius: 20,
          child: Icon(Icons.emoji_events, size: 22),
        ),
      ),
    );
  }

  void _openCompetition(BuildContext context, CompetitionInfo competition) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LeagueMatchesScreen(
          competition: competition,
          apiService: widget.apiService,
          selectedDate: widget.selectedDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final competitions = widget.country.competitions;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(title: Text(widget.country.name)),
      body: competitions.isEmpty
          ? const Center(
              child: Text('No hay competiciones disponibles para este país.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: competitions.length,
              itemBuilder: (context, index) {
                final comp = competitions[index];
                final favItem = _buildCompetitionFavoriteItem(comp);
                final isFav = FavoritesService.instance.isFavorite(
                  favItem.type,
                  favItem.id,
                );

                return Card(
                  color: const Color(0xFFF4F9FF),
                  child: ListTile(
                    leading: _buildLeagueLogo(comp.logo),
                    title: Text(comp.name),
                    subtitle: Text('${comp.matches.length} partidos'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: isFav
                              ? 'Quitar de favoritos'
                              : 'Añadir a favoritos',
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav
                                ? AppStyles.royalBlue
                                : AppStyles.navyDark,
                          ),
                          onPressed: () => _onToggleFavorite(comp),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => _openCompetition(context, comp),
                  ),
                );
              },
            ),
    );
  }
}
// Uso el competitionLogo desde la competición hacia LeagueMatchesCard para mantener coherencia visual en todas las pantallas donde se listan partidos.
// Mantengo CompetitionsScreen y LeagueMatchesScreen separadas para conservar la navegación por país y competición de forma modular.
// Muestro las competiciones disponibles de un país con su logo y número de partidos para entrar directo a cada torneo.

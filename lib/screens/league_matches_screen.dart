import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../models/match.dart';
import '../services/favorites_services.dart';
import '../services/football_api_service.dart';
import '../styles/app_styles.dart';
import '../widgets/league_matches_card.dart';

class LeagueMatchesScreen extends StatefulWidget {
  const LeagueMatchesScreen({
    super.key,
    required this.competition,
    this.apiService,
    this.selectedDate,
  });

  final CompetitionInfo competition;
  final FootballApiService? apiService;
  final String? selectedDate;

  @override
  State<LeagueMatchesScreen> createState() => _LeagueMatchesScreenState();
}

class _LeagueMatchesScreenState extends State<LeagueMatchesScreen> {
  late final FootballApiService _api =
      widget.apiService ?? FootballApiService();
  late List<Match> _matches = List<Match>.from(widget.competition.matches);
  bool _loading = false;
  String? _error;

  String get _favId =>
      '${widget.competition.country}|${widget.competition.name}';

  @override
  void initState() {
    super.initState();
    FavoritesService.instance.addListener(_refresh);
    FavoritesService.instance.loadFavorites();
    if (_matches.isEmpty && widget.competition.slug.trim().isNotEmpty) {
      _loadCompetitionMatches();
    }
  }

  @override
  void dispose() {
    FavoritesService.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _loadCompetitionMatches() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetched = await _api.fetchMatches(
        sport: 'football',
        limit: 60,
        date: widget.selectedDate,
        competition: widget.competition.slug,
      );
      if (!mounted) return;
      setState(() {
        _matches = fetched;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  bool _isLive(Match m) {
    final s = '${m.status ?? ''} ${m.statusText ?? ''}'.toLowerCase().trim();
    if (s.contains('finished') ||
        s.contains('ft') ||
        s.contains('final') ||
        s.contains('ended') ||
        s.contains('full-time') ||
        s.contains('full time') ||
        s.contains('not started') ||
        s == 'ns') {
      return false;
    }
    if (s.contains('live') ||
        s.contains('in progress') ||
        s.contains('1st half') ||
        s.contains('2nd half') ||
        s.contains('ht') ||
        s.contains('half')) {
      return true;
    }
    final min = (m.liveMinute ?? '').trim();
    return min.isNotEmpty && m.homeScore != null && m.awayScore != null;
  }

  void _toggleFavorite() {
    FavoritesService.instance.toggleFavorite(
      FavoriteItem(
        id: _favId,
        type: FavoriteType.league,
        title: widget.competition.name,
        subtitle: widget.competition.country,
        slug: widget.competition.slug,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFav = FavoritesService.instance.isFavorite(
      FavoriteType.league,
      _favId,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(
        title: Text(widget.competition.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCompetitionMatches,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, style: AppStyles.subtitleStyle),
              ),
            )
          : _matches.isEmpty
          ? const Center(
              child: Text(
                'No hay partidos disponibles para esta competición.',
                style: AppStyles.subtitleStyle,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                LeagueMatchesCard(
                  competitionName: widget.competition.name,
                  countryName: widget.competition.country,
                  competitionLogo: widget.competition.logo,
                  matches: _matches,
                  isFavorite: isFav,
                  onToggleFavorite: _toggleFavorite,
                  isLiveChecker: _isLive,
                ),
              ],
            ),
    );
  }
}
// Propago competitionLogo desde la competición hacia LeagueMatchesCard para mantener coherencia visual en todas las pantallas donde se listan partidos.
// Mantengo CompetitionsScreen y LeagueMatchesScreen separadas para conservar la navegación por país y competición de forma modular.

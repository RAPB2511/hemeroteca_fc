import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../models/match.dart';
import '../services/favorites_services.dart';
import '../services/football_api_service.dart';
import '../styles/app_styles.dart';
import '../utils/football_localization.dart';
import '../widgets/league_matches_card.dart';
import '../widgets/matches_explore_sections.dart';
import 'competitions_screen.dart';

enum _TopTab { matches, championships }

class _LeagueSection {
  _LeagueSection({
    required this.keyId,
    required this.compName,
    required this.countryName,
    required this.rank,
    required this.matches,
    this.logoUrl,
    this.slug,
  });

  final String keyId;
  final String compName;
  final String countryName;
  final int rank;
  final List<Match> matches;
  String? logoUrl;
  final String? slug;
}

class CountriesScreen extends StatefulWidget {
  const CountriesScreen({super.key});

  @override
  State<CountriesScreen> createState() => _CountriesScreenState();
}

class _CountriesScreenState extends State<CountriesScreen> {
  final FootballApiService _api = FootballApiService();
  final TextEditingController _searchCtrl = TextEditingController();

  _TopTab _tab = _TopTab.matches;
  bool _searchOpen = false;
  String _query = '';
  String _date = _isoDate(DateTime.now());
  bool _loading = true;
  String? _error;

  List<Match> _matches = [];
  List<CountryGroup> _countries = [];

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _dayLabel {
    final now = DateTime.now();
    if (_date == _isoDate(now)) return 'Hoy · $_date';
    if (_date == _isoDate(now.subtract(const Duration(days: 1)))) {
      return 'Ayer · $_date';
    }
    if (_date == _isoDate(now.add(const Duration(days: 1)))) {
      return 'Mañana · $_date';
    }
    return _date;
  }

  @override
  void initState() {
    super.initState();
    FavoritesService.instance.addListener(_refresh);
    FavoritesService.instance.loadFavorites();
    _load();
  }

  @override
  void dispose() {
    FavoritesService.instance.removeListener(_refresh);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final matches = await _api.fetchCombinedMatches(
        sport: 'football',
        date: _date,
      );
      final countries = _api.buildCountriesFromMatches(matches);
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _countries = countries;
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

  void _changeDay(int delta) {
    final base = DateTime.tryParse(_date) ?? DateTime.now();
    setState(() => _date = _isoDate(base.add(Duration(days: delta))));
    _load();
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

  bool _isLowerOrYouthCategory(String comp, String slug) {
    final text = ' ${'$comp$slug'.toLowerCase()} ';
    const blockedTokens = <String>[
      'primavera',
      'u20',
      'u19',
      'u21',
      'u18',
      'u17',
      'youth',
      'amateur',
      'eccellenza',
      'regional',
      'segunda',
      'hypermotion',
      'rfef',
      '2.',
      '3.',
      '4.',
      '5.',
      '2-bundesliga',
      'bundesliga 2',
      'bundesliga 3',
      'bundesliga 4',
      'bundesliga 5',
      'ligue 2',
      'championship',
      'serie b',
      'women',
      'femenina',
      'reserve',
      ' b ',
      '-b-',
    ];
    for (final token in blockedTokens) {
      if (text.contains(token)) return true;
    }
    return false;
  }

  int _firstDivisionTopFiveRank(String comp, String country, String slug) {
    if (_isLowerOrYouthCategory(comp, slug)) return 999;

    final c = comp.toLowerCase().trim();
    final co = country.toLowerCase().trim();
    final sl = slug.toLowerCase().trim();

    if ((co.contains('españa') || co.contains('spain')) &&
        (c.contains('la liga') ||
            c.contains('laliga') ||
            sl.contains('la-liga'))) {
      return 0;
    }
    if ((co.contains('italia') || co.contains('italy')) &&
        (c.contains('serie a') || sl.contains('serie-a'))) {
      return 1;
    }
    if ((co.contains('francia') || co.contains('france')) &&
        (c.contains('ligue 1') || sl.contains('ligue-1'))) {
      return 2;
    }
    if ((co.contains('inglaterra') || co.contains('england')) &&
        (c.contains('premier league') || sl.contains('premier-league'))) {
      return 3;
    }
    if ((co.contains('alemania') || co.contains('germany')) &&
        (c.contains('bundesliga') || sl.contains('bundesliga'))) {
      return 4;
    }
    return 999;
  }

  List<_LeagueSection> get _topFiveFirstDivisionSections {
    final q = _query.trim().toLowerCase();
    final map = <String, _LeagueSection>{};

    for (final m in _matches) {
      final rawComp = m.competition ?? 'Competición';
      final rawCountry = m.country ?? '';
      final slug = m.competitionSlug ?? '';
      final rank = _firstDivisionTopFiveRank(rawComp, rawCountry, slug);
      if (rank >= 5) continue;

      if ((m.status ?? '').toLowerCase().contains('cancel')) continue;

      final country = FootballLocalization.localizeCountry(rawCountry);
      final comp = FootballLocalization.localizeCompetition(
        rawComp,
        countryName: country,
      );

      if (q.isNotEmpty &&
          !m.homeTeam.toLowerCase().contains(q) &&
          !m.awayTeam.toLowerCase().contains(q) &&
          !comp.toLowerCase().contains(q) &&
          !country.toLowerCase().contains(q)) {
        continue;
      }

      final key = '$country\vert{}$comp';
      final section = map.putIfAbsent(
        key,
        () => _LeagueSection(
          keyId: key,
          compName: comp,
          countryName: country,
          rank: rank,
          matches: <Match>[],
          logoUrl: m.competitionLogo,
          slug: slug,
        ),
      );
      section.logoUrl ??= m.competitionLogo;
      section.matches.add(m);
    }

    final list = map.values.toList();
    for (final s in list) {
      s.matches.sort(
        (a, b) => (_isLive(a) ? 0 : 1).compareTo(_isLive(b) ? 0 : 1),
      );
    }
    list.sort((a, b) => a.rank.compareTo(b.rank));
    return list;
  }

  void _toggleLeagueFavorite(_LeagueSection s) {
    FavoritesService.instance.toggleFavorite(
      FavoriteItem(
        id: s.keyId,
        type: FavoriteType.league,
        title: s.compName,
        subtitle: s.countryName,
        slug: s.slug,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top5 = _topFiveFirstDivisionSections;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(
        title: const Text('Hemeroteca FC'),
        actions: [
          IconButton(
            icon: Icon(_searchOpen ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) {
                _query = '';
                _searchCtrl.clear();
              }
            }),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          if (_searchOpen)
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Buscar equipo, liga o país...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
          _buildTopBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!, style: AppStyles.subtitleStyle))
                : _tab == _TopTab.matches
                ? _buildMatchesTab(top5)
                : _buildChampionshipsTab(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: const Color(0xFFDCEBFF),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Partidos')),
                  selected: _tab == _TopTab.matches,
                  selectedColor: AppStyles.royalBlue,
                  onSelected: (_) => setState(() => _tab = _TopTab.matches),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Campeonatos')),
                  selected: _tab == _TopTab.championships,
                  selectedColor: AppStyles.royalBlue,
                  onSelected: (_) =>
                      setState(() => _tab = _TopTab.championships),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppStyles.royalBlue),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, size: 20),
                  onPressed: () => _changeDay(-1),
                ),
                Expanded(child: Center(child: Text(_dayLabel))),
                IconButton(
                  icon: const Icon(Icons.chevron_right, size: 20),
                  onPressed: () => _changeDay(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchesTab(List<_LeagueSection> top5) {
    final favs = FavoritesService.instance;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final s in top5)
          LeagueMatchesCard(
            competitionName: s.compName,
            countryName: s.countryName,
            competitionLogo: s.logoUrl,
            matches: s.matches,
            isFavorite: favs.isFavorite(FavoriteType.league, s.keyId),
            onToggleFavorite: () => _toggleLeagueFavorite(s),
            isLiveChecker: _isLive,
          ),
        MatchesExploreSections(countries: _countries, isLiveChecker: _isLive),
      ],
    );
  }

  Widget _buildChampionshipsTab() {
    final sorted = [..._countries]
      ..sort(
        (a, b) =>
            FootballLocalization.localizeCountry(a.name)
                .compareTo(FootballLocalization.localizeCountry(b.name)),
      );

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: sorted.length,
      itemBuilder: (context, idx) {
        final g = sorted[idx];
        return Card(
          color: const Color(0xFFF4F9FF),
          child: ListTile(
            title: Text(FootballLocalization.localizeCountry(g.name)),
            subtitle: Text('${g.competitions.length} campeonatos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CompetitionsScreen(
                  country: g,
                  apiService: _api,
                  selectedDate: _date,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
// Ordeno y priorizo arriba solo las primeras divisiones de España, Italia, Francia, Inglaterra y Alemania para tener un acceso directo y limpio a las ligas principales.
// Descarto categorías inferiores, filiales, juveniles, femeninas y divisiones numeradas en la vista principal para mantener el foco en la máxima categoría.
// Valido primero que el partido no esté finalizado ni sin empezar antes de marcarlo como en directo, evitando falsos positivos por minutos residuales de la API.
// Integro selector de fecha (día anterior, hoy, día siguiente), búsqueda en vivo y pestañas para alternar entre partidos y campeonatos.

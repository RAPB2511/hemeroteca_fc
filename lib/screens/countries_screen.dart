import 'dart:async';

import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../models/match.dart';
import '../services/favorites_services.dart';
import '../services/football_api_service.dart';
import '../services/match_push_service.dart';
import '../styles/app_styles.dart';
import '../utils/football_localization.dart';
import '../widgets/league_matches_card.dart';
import '../widgets/matches_explore_sections.dart';
import 'competitions_screen.dart';
import 'home_shell_screen.dart';

enum _TopTab { matches, championships }

enum _SearchResultKind { team, competition }

class _SearchEntityResult {
  const _SearchEntityResult({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    this.slug,
    this.logoUrl,
  });

  final _SearchResultKind kind;
  final String id;
  final String title;
  final String? subtitle;
  final String? slug;
  final String? logoUrl;
}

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
  State<CountriesScreen> createState() => CountriesScreenState();
}

class CountriesScreenState extends State<CountriesScreen> {
  final FootballApiService _api = FootballApiService();
  final TextEditingController _searchCtrl = TextEditingController();

  _TopTab _tab = _TopTab.matches;
  bool _searchOpen = false;
  String _query = '';
  String _date = _isoDate(DateTime.now());
  bool _loading = true;
  String? _error;

  Timer? _searchDebounce;
  bool _searching = false;
  List<_SearchEntityResult> _searchResults = const <_SearchEntityResult>[];

  List<Match> _matches = [];
  List<CountryGroup> _countries = [];

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void resetTabState() {
    if (!mounted) return;
    _searchDebounce?.cancel();
    _searchCtrl.clear();
    final today = _isoDate(DateTime.now());
    final dateChanged = _date != today;
    setState(() {
      _tab = _TopTab.matches;
      _searchOpen = false;
      _query = '';
      _searching = false;
      _searchResults = const <_SearchEntityResult>[];
      if (dateChanged) {
        _date = today;
      }
    });
    if (dateChanged) {
      _load();
    }
  }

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
    _searchDebounce?.cancel();
    FavoritesService.instance.removeListener(_refresh);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    setState(() => _query = value);

    _searchDebounce?.cancel();
    if (trimmed.isEmpty) {
      setState(() {
        _searching = false;
        _searchResults = const <_SearchEntityResult>[];
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _runEntitySearch(trimmed);
    });
  }

  String? _extractLogo(Map<dynamic, dynamic> map) {
    for (final key in const [
      'logo',
      'logo_url',
      'logoUrl',
      'image',
      'img',
      'badge',
      'crest',
      'avatar',
    ]) {
      final val = map[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return null;
  }

  String? _extractSubtitle(Map<dynamic, dynamic> map) {
    final parts = <String>[];
    for (final key in const [
      'country',
      'country_name',
      'league',
      'competition',
    ]) {
      final val = map[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        final clean = val.toString().trim();
        if (!parts.contains(clean)) parts.add(clean);
      }
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  void _collectEntitiesFromNode(
    dynamic node,
    List<_SearchEntityResult> out, {
    _SearchResultKind? forcedKind,
  }) {
    if (node is List) {
      for (final item in node) {
        _collectEntitiesFromNode(item, out, forcedKind: forcedKind);
      }
      return;
    }

    if (node is! Map) return;

    final map = Map<dynamic, dynamic>.from(node);
    final rawType = (map['type'] ?? map['entity_type'] ?? map['kind'] ?? '')
        .toString()
        .toLowerCase();

    _SearchResultKind? kind = forcedKind;
    if (kind == null) {
      if (rawType.contains('team') ||
          rawType.contains('equipo') ||
          rawType.contains('club')) {
        kind = _SearchResultKind.team;
      } else if (rawType.contains('comp') ||
          rawType.contains('league') ||
          rawType.contains('liga') ||
          rawType.contains('tournament')) {
        kind = _SearchResultKind.competition;
      }
    }

    final title = (map['name'] ??
            map['title'] ??
            map['team_name'] ??
            map['competition_name'] ??
            '')
        .toString()
        .trim();

    if (kind != null && title.isNotEmpty) {
      final rawId = (map['id'] ?? map['slug'] ?? '').toString().trim();
      final slug = (map['slug'] ?? '').toString().trim();
      final subtitle = _extractSubtitle(map);
      final logo = _extractLogo(map);

      final id = rawId.isNotEmpty
          ? rawId
          : '${kind.name}_${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';

      final alreadyExists = out.any(
        (e) => e.kind == kind && e.title.toLowerCase() == title.toLowerCase(),
      );
      if (!alreadyExists) {
        out.add(
          _SearchEntityResult(
            kind: kind,
            id: id,
            title: title,
            subtitle: subtitle,
            slug: slug.isNotEmpty ? slug : null,
            logoUrl: logo,
          ),
        );
      }
    }

    map.forEach((key, value) {
      if (value is List || value is Map) {
        final k = key.toString().toLowerCase();
        _SearchResultKind? nextKind;
        if (k.contains('team') || k.contains('equipo') || k.contains('club')) {
          nextKind = _SearchResultKind.team;
        } else if (k.contains('comp') ||
            k.contains('league') ||
            k.contains('liga') ||
            k.contains('tournament')) {
          nextKind = _SearchResultKind.competition;
        }
        _collectEntitiesFromNode(
          value,
          out,
          forcedKind: nextKind ?? forcedKind,
        );
      }
    });
  }

  List<_SearchEntityResult> _fallbackLocalSearch(String term) {
    final q = term.toLowerCase();
    final results = <_SearchEntityResult>[];

    for (final c in _countries) {
      final locCountry = FootballLocalization.localizeCountry(c.name);
      for (final comp in c.competitions) {
        final locComp = FootballLocalization.localizeCompetition(
          comp.name,
          countryName: locCountry,
        );
        if (locComp.toLowerCase().contains(q) ||
            comp.name.toLowerCase().contains(q) ||
            locCountry.toLowerCase().contains(q)) {
          final keyId = '$locCountry|$locComp';
          if (!results.any(
            (e) => e.kind == _SearchResultKind.competition && e.id == keyId,
          )) {
            results.add(
              _SearchEntityResult(
                kind: _SearchResultKind.competition,
                id: keyId,
                title: locComp,
                subtitle: locCountry,
                slug: comp.slug,
                logoUrl: comp.logo,
              ),
            );
          }
        }
      }
    }

    for (final m in _matches) {
      if (m.homeTeam.toLowerCase().contains(q)) {
        final id =
            'team_${m.homeTeam.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
        if (!results.any(
          (e) =>
              e.kind == _SearchResultKind.team &&
              e.title.toLowerCase() == m.homeTeam.toLowerCase(),
        )) {
          results.add(
            _SearchEntityResult(
              kind: _SearchResultKind.team,
              id: id,
              title: m.homeTeam,
              subtitle: [
                if (m.country != null && m.country!.trim().isNotEmpty)
                  m.country!.trim(),
                if (m.competition != null && m.competition!.trim().isNotEmpty)
                  m.competition!.trim(),
              ].join(' · '),
              logoUrl: m.homeLogo,
            ),
          );
        }
      }
      if (m.awayTeam.toLowerCase().contains(q)) {
        final id =
            'team_${m.awayTeam.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
        if (!results.any(
          (e) =>
              e.kind == _SearchResultKind.team &&
              e.title.toLowerCase() == m.awayTeam.toLowerCase(),
        )) {
          results.add(
            _SearchEntityResult(
              kind: _SearchResultKind.team,
              id: id,
              title: m.awayTeam,
              subtitle: [
                if (m.country != null && m.country!.trim().isNotEmpty)
                  m.country!.trim(),
                if (m.competition != null && m.competition!.trim().isNotEmpty)
                  m.competition!.trim(),
              ].join(' · '),
              logoUrl: m.awayLogo,
            ),
          );
        }
      }
    }

    return results;
  }

  Future<void> _runEntitySearch(String term) async {
    setState(() => _searching = true);
    final collected = <_SearchEntityResult>[];

    try {
      final raw = await _api.fetchEntities(
        query: term,
        sport: 'football',
        limit: 20,
      );
      _collectEntitiesFromNode(raw, collected);
    } catch (_) {
      // Si falla el endpoint de búsqueda, usamos el respaldo local.
    }

    for (final localItem in _fallbackLocalSearch(term)) {
      final exists = collected.any(
        (e) =>
            e.kind == localItem.kind &&
            e.title.toLowerCase() == localItem.title.toLowerCase(),
      );
      if (!exists) {
        collected.add(localItem);
      }
    }

    if (!mounted || _query.trim().toLowerCase() != term.toLowerCase()) return;
    setState(() {
      _searchResults = collected;
      _searching = false;
    });
  }

  FavoriteItem _toFavoriteItem(_SearchEntityResult r) {
    final cleanLogo = (r.logoUrl ?? '').trim();
    if (r.kind == _SearchResultKind.team) {
      return FavoriteItem(
        id: r.id,
        type: FavoriteType.team,
        title: r.title,
        subtitle: r.subtitle,
        logoUrl: cleanLogo.isNotEmpty ? cleanLogo : null,
      );
    }
    return FavoriteItem(
      id: r.id,
      type: FavoriteType.league,
      title: r.title,
      subtitle: r.subtitle,
      slug: r.slug,
      logoUrl: cleanLogo.isNotEmpty ? cleanLogo : null,
    );
  }

  Future<void> _toggleSearchResultFavorite(_SearchEntityResult r) async {
    final item = _toFavoriteItem(r);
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

      final key = '$country|$comp';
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

  Future<void> _toggleLeagueFavorite(_LeagueSection s) async {
    final cleanLogo = (s.logoUrl ?? '').trim();
    final item = FavoriteItem(
      id: s.keyId,
      type: FavoriteType.league,
      title: s.compName,
      subtitle: s.countryName,
      slug: s.slug,
      logoUrl: cleanLogo.isNotEmpty ? cleanLogo : null,
    );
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

  Widget _buildSearchLeading(_SearchEntityResult r) {
    final cleanLogo = (r.logoUrl ?? '').trim();
    final fallbackIcon = r.kind == _SearchResultKind.team
        ? Icons.shield_outlined
        : Icons.emoji_events_outlined;

    if (cleanLogo.isEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: AppStyles.skyTint,
        child: Icon(fallbackIcon, color: AppStyles.royalBlue, size: 22),
      );
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: Image.network(
        cleanLogo,
        width: 40,
        height: 40,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => CircleAvatar(
          radius: 20,
          backgroundColor: AppStyles.skyTint,
          child: Icon(fallbackIcon, color: AppStyles.royalBlue, size: 22),
        ),
      ),
    );
  }

  Widget _buildSearchBody() {
    if (_searching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No se encontraron equipos ni competiciones para "${_query.trim()}".',
            textAlign: TextAlign.center,
            style: AppStyles.subtitleStyle,
          ),
        ),
      );
    }

    final favs = FavoritesService.instance;

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final r = _searchResults[index];
        final favItem = _toFavoriteItem(r);
        final isFav = favs.isFavorite(
          favItem.type,
          favItem.id,
          title: favItem.title,
        );
        final kindLabel =
            r.kind == _SearchResultKind.team ? 'Equipo' : 'Competición';
        final fullSubtitle = [
          kindLabel,
          if (r.subtitle != null && r.subtitle!.trim().isNotEmpty)
            r.subtitle!.trim(),
        ].join(' · ');

        return Card(
          color: const Color(0xFFF4F9FF),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: _buildSearchLeading(r),
            title: Text(
              r.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppStyles.navyDark,
              ),
            ),
            subtitle: Text(fullSubtitle, style: AppStyles.subtitleStyle),
            trailing: IconButton(
              tooltip: isFav ? 'Quitar de favoritos' : 'Añadir a favoritos',
              icon: Icon(
                isFav ? Icons.favorite : Icons.favorite_border,
                color: isFav ? AppStyles.royalBlue : AppStyles.navyDark,
              ),
              onPressed: () => _toggleSearchResultFavorite(r),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final top5 = _topFiveFirstDivisionSections;
    final hasQuery = _searchOpen && _query.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          tooltip: 'Abrir menú',
          onPressed: HomeShellScreen.openDrawer,
        ),
        title: const Text('Hemeroteca FC'),
        actions: [
          IconButton(
            icon: Icon(_searchOpen ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) {
                _searchDebounce?.cancel();
                _query = '';
                _searchResults = const <_SearchEntityResult>[];
                _searching = false;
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
                  hintText: 'Buscar equipo o competición...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
          if (!hasQuery) _buildTopBar(),
          Expanded(
            child: hasQuery
                ? _buildSearchBody()
                : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child:
                                Text(_error!, style: AppStyles.subtitleStyle))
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
                  label: Center(
                    child: Text(
                      'Partidos',
                      style: TextStyle(
                        color: _tab == _TopTab.matches
                            ? Colors.white
                            : AppStyles.navyDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  selected: _tab == _TopTab.matches,
                  selectedColor: AppStyles.royalBlue,
                  backgroundColor: Colors.white,
                  checkmarkColor: Colors.white,
                  onSelected: (_) => setState(() => _tab = _TopTab.matches),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Center(
                    child: Text(
                      'Campeonatos',
                      style: TextStyle(
                        color: _tab == _TopTab.championships
                            ? Colors.white
                            : AppStyles.navyDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  selected: _tab == _TopTab.championships,
                  selectedColor: AppStyles.royalBlue,
                  backgroundColor: Colors.white,
                  checkmarkColor: Colors.white,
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
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: AppStyles.navyDark,
                  ),
                  onPressed: () => _changeDay(-1),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _dayLabel,
                      style: const TextStyle(
                        color: AppStyles.navyDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppStyles.navyDark,
                  ),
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
            isFavorite: favs.isFavorite(
              FavoriteType.league,
              s.keyId,
              title: s.compName,
            ),
            onToggleFavorite: () => _toggleLeagueFavorite(s),
            isLiveChecker: _isLive,
          ),
        MatchesExploreSections(countries: _countries, isLiveChecker: _isLive),
      ],
    );
  }

  Widget _buildChampionshipsTab() {
    final sorted = [..._countries]..sort(
        (a, b) => FootballLocalization.localizeCountry(a.name)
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
            title: Text(
              FootballLocalization.localizeCountry(g.name),
              style: const TextStyle(color: AppStyles.navyDark),
            ),
            subtitle: Text(
              '${g.competitions.length} campeonatos',
              style: AppStyles.subtitleStyle,
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppStyles.navyDark,
            ),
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

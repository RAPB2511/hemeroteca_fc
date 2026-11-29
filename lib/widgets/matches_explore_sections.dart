import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../models/match.dart';
import '../services/favorites_services.dart';
import '../styles/app_styles.dart';
import '../utils/football_localization.dart';
import 'league_matches_card.dart';

class MatchesExploreSections extends StatefulWidget {
  const MatchesExploreSections({
    super.key,
    required this.countries,
    required this.isLiveChecker,
  });

  final List<CountryGroup> countries;
  final bool Function(Match match) isLiveChecker;

  @override
  State<MatchesExploreSections> createState() => _MatchesExploreSectionsState();
}

class _MatchesExploreSectionsState extends State<MatchesExploreSections> {
  bool _internationalOpen = false;
  String? _selectedIntlComp;

  bool _continentsOpen = false;
  String? _selectedContinent;
  String? _selectedCountryInContinent;

  final Set<String> _openCountries = <String>{};
  String? _selectedCompKey;

  int _pinnedCountryOrder(CountryGroup g) {
    final loc = FootballLocalization.localizeCountry(g.name).toLowerCase();
    final raw = g.name.toLowerCase();
    if (loc == 'españa' || raw == 'spain') return 0;
    if (loc == 'inglaterra' || raw == 'england') return 1;
    if (loc == 'francia' || raw == 'france') return 2;
    if (loc == 'italia' || raw == 'italy') return 3;
    if (loc == 'alemania' || raw == 'germany') return 4;
    return 999;
  }

  bool _isNationalTeamComp(CompetitionInfo comp, String countryName) {
    final text = '${comp.name} ${comp.slug}$countryName'.toLowerCase();
    const nationalKeywords = <String>[
      'international',
      'internacional',
      'world cup',
      'mundial',
      'euro ',
      'european championship',
      'copa america',
      'copa américa',
      'nations league',
      'liga de naciones',
      'friendly',
      'amistoso',
      'qualification',
      'clasificación',
      'clasificacion',
      'afcon',
      'copa africa',
      'copa áfrica',
      'asian cup',
      'gold cup',
      'copa oro',
      'u-21',
      'u-20',
      'u-19',
      'u-17',
      'national',
      'selección',
      'seleccion',
    ];
    for (final kw in nationalKeywords) {
      if (text.contains(kw)) return true;
    }
    return false;
  }

  bool _isRealContinent(String continent) {
    final c = continent.trim().toLowerCase();
    return c.isNotEmpty &&
        c != 'internacional' &&
        c != 'international' &&
        c != 'mundo' &&
        c != 'world';
  }

  bool _isExcludedCompForCountry(CountryGroup g, String compName) {
    if (_pinnedCountryOrder(g) != 0) return false;
    final lower = compName.toLowerCase();
    return lower.contains('amateur') ||
        lower.contains('regional') ||
        lower.contains('eccellenza');
  }

  void _toggleCompFav({
    required String keyId,
    required String title,
    required String subtitle,
    String? slug,
  }) {
    FavoritesService.instance.toggleFavorite(
      FavoriteItem(
        id: keyId,
        type: FavoriteType.league,
        title: title,
        subtitle: subtitle,
        slug: slug,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nationalComps = <CompetitionInfo>[];
    for (final g in widget.countries) {
      final cName = FootballLocalization.localizeCountry(g.name);
      for (final comp in g.competitions) {
        if (_isNationalTeamComp(comp, cName)) {
          nationalComps.add(comp);
        }
      }
    }

    final sortedCountries = [...widget.countries]
      ..sort((a, b) {
        final pa = _pinnedCountryOrder(a);
        final pb = _pinnedCountryOrder(b);
        if (pa != pb) return pa.compareTo(pb);
        return FootballLocalization.localizeCountry(a.name)
            .toLowerCase()
            .compareTo(
              FootballLocalization.localizeCountry(b.name).toLowerCase(),
            );
      });

    final pinnedCountries = sortedCountries
        .where((g) => _pinnedCountryOrder(g) < 5)
        .toList();
    final remainingCountries = sortedCountries
        .where((g) => _pinnedCountryOrder(g) >= 5)
        .toList();

    return Column(
      children: [
        _buildInternationalBlock(nationalComps),
        const SizedBox(height: 8),
        _buildContinentsBlock(sortedCountries),
        const SizedBox(height: 8),
        for (final country in pinnedCountries) ...[
          _buildSingleCountryBlock(country),
          const SizedBox(height: 8),
        ],
        for (final country in remainingCountries) ...[
          _buildSingleCountryBlock(country),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildInternationalBlock(List<CompetitionInfo> comps) {
    final favs = FavoritesService.instance;

    return Card(
      color: const Color(0xFFEBF4FF),
      child: Column(
        children: [
          ListTile(
            title: const Text(
              'Internacional',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppStyles.navyDark,
              ),
            ),
            subtitle: Text('${comps.length} competiciones de selecciones'),
            trailing: Icon(
              _internationalOpen ? Icons.expand_less : Icons.expand_more,
            ),
            onTap: () =>
                setState(() => _internationalOpen = !_internationalOpen),
          ),
          if (_internationalOpen)
            for (final comp in comps) ...[
              const Divider(height: 1),
              ListTile(
                dense: true,
                title: Text(comp.name),
                subtitle: Text('${comp.matches.length} partidos'),
                trailing: Icon(
                  _selectedIntlComp == comp.name
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
                onTap: () => setState(() {
                  _selectedIntlComp = _selectedIntlComp == comp.name
                      ? null
                      : comp.name;
                }),
              ),
              if (_selectedIntlComp == comp.name) ...[
                Builder(
                  builder: (_) {
                    final keyId = 'Internacional|${comp.name}';
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: LeagueMatchesCard(
                        competitionName: comp.name,
                        countryName: 'Internacional',
                        competitionLogo: comp.logo,
                        matches: comp.matches,
                        isFavorite: favs.isFavorite(FavoriteType.league, keyId),
                        onToggleFavorite: () => _toggleCompFav(
                          keyId: keyId,
                          title: comp.name,
                          subtitle: 'Internacional',
                          slug: comp.slug,
                        ),
                        isLiveChecker: widget.isLiveChecker,
                      ),
                    );
                  },
                ),
              ],
            ],
        ],
      ),
    );
  }

  Widget _buildContinentsBlock(List<CountryGroup> countries) {
    final favs = FavoritesService.instance;
    final byContinent = <String, List<CountryGroup>>{};
    for (final g in countries) {
      final cName = FootballLocalization.localizeCountry(g.name);
      final cont = FootballLocalization.continentForCountry(cName);
      if (!_isRealContinent(cont)) continue;
      byContinent.putIfAbsent(cont, () => <CountryGroup>[]).add(g);
    }

    return Card(
      color: const Color(0xFFEBF4FF),
      child: Column(
        children: [
          ListTile(
            title: const Text(
              'Continentes',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppStyles.navyDark,
              ),
            ),
            subtitle: Text('${byContinent.length} continentes'),
            trailing: Icon(
              _continentsOpen ? Icons.expand_less : Icons.expand_more,
            ),
            onTap: () => setState(() => _continentsOpen = !_continentsOpen),
          ),
          if (_continentsOpen)
            for (final entry in byContinent.entries) ...[
              const Divider(height: 1),
              ListTile(
                dense: true,
                title: Text(entry.key),
                trailing: Icon(
                  _selectedContinent == entry.key
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
                onTap: () => setState(() {
                  _selectedContinent = _selectedContinent == entry.key
                      ? null
                      : entry.key;
                  _selectedCountryInContinent = null;
                }),
              ),
              if (_selectedContinent == entry.key)
                for (final country in entry.value) ...[
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.only(left: 28, right: 16),
                    title: Text(
                      FootballLocalization.localizeCountry(country.name),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => setState(() {
                      _selectedCountryInContinent =
                          _selectedCountryInContinent == country.name
                          ? null
                          : country.name;
                    }),
                  ),
                  if (_selectedCountryInContinent == country.name)
                    for (final comp in country.competitions) ...[
                      Builder(
                        builder: (_) {
                          final locCountry =
                              FootballLocalization.localizeCountry(
                                country.name,
                              );
                          final keyId = '$locCountry\vert{}${comp.name}';
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: LeagueMatchesCard(
                              competitionName: comp.name,
                              countryName: locCountry,
                              competitionLogo: comp.logo,
                              matches: comp.matches,
                              isFavorite: favs.isFavorite(
                                FavoriteType.league,
                                keyId,
                              ),
                              onToggleFavorite: () => _toggleCompFav(
                                keyId: keyId,
                                title: comp.name,
                                subtitle: locCountry,
                                slug: comp.slug,
                              ),
                              isLiveChecker: widget.isLiveChecker,
                            ),
                          );
                        },
                      ),
                    ],
                ],
            ],
        ],
      ),
    );
  }

  Widget _buildSingleCountryBlock(CountryGroup country) {
    final favs = FavoritesService.instance;
    final locName = FootballLocalization.localizeCountry(country.name);
    final isOpen = _openCountries.contains(country.name);
    final comps = country.competitions
        .where((c) => !_isExcludedCompForCountry(country, c.name))
        .toList();

    return Card(
      color: const Color(0xFFEBF4FF),
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            title: Text(
              locName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppStyles.navyDark,
              ),
            ),
            subtitle: Text('${comps.length} competiciones'),
            trailing: Icon(isOpen ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() {
              isOpen
                  ? _openCountries.remove(country.name)
                  : _openCountries.add(country.name);
            }),
          ),
          if (isOpen)
            for (final comp in comps) ...[
              const Divider(height: 1),
              ListTile(
                dense: true,
                title: Text(comp.name),
                subtitle: Text('${comp.matches.length} partidos'),
                trailing: Icon(
                  _selectedCompKey == '${country.name}\vert{}${comp.name}'
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                ),
                onTap: () => setState(() {
                  final key = '${country.name}\vert{}${comp.name}';
                  _selectedCompKey = _selectedCompKey == key ? null : key;
                }),
              ),
              if (_selectedCompKey == '${country.name}\vert{}${comp.name}') ...[
                Builder(
                  builder: (_) {
                    final keyId = '$locName\vert{}${comp.name}';
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: LeagueMatchesCard(
                        competitionName: comp.name,
                        countryName: locName,
                        competitionLogo: comp.logo,
                        matches: comp.matches,
                        isFavorite: favs.isFavorite(FavoriteType.league, keyId),
                        onToggleFavorite: () => _toggleCompFav(
                          keyId: keyId,
                          title: comp.name,
                          subtitle: locName,
                          slug: comp.slug,
                        ),
                        isLiveChecker: widget.isLiveChecker,
                      ),
                    );
                  },
                ),
              ],
            ],
        ],
      ),
    );
  }
}
// Organizo la exploración debajo del Top 5 con Internacional (selecciones), Continentes (continente -> país -> liga/partidos), España (sin amateur), Inglaterra, Francia, Italia, Alemania y el resto de países en orden alfabético.
// Separo los

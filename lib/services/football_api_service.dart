import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/competition_group.dart';
import '../models/match.dart';

class FootballApiService {
  FootballApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _baseUrl = 'https://sportscore.com';

  static const List<String> _topFiveSlugs = <String>[
    'spanish-la-liga',
    'italian-serie-a',
    'french-ligue-1',
    'english-premier-league',
    'german-bundesliga',
    'bundesliga',
  ];

  Future<List<Match>> fetchMatches({
    String sport = 'football',
    int limit = 200,
    String? date,
    String? status,
    String? competition,
    String? team,
  }) async {
    final query = <String, String>{'sport': sport, 'limit': limit.toString()};
    if (date != null && date.trim().isNotEmpty) {
      query['date'] = date.trim();
    }
    if (status != null && status.trim().isNotEmpty) {
      query['status'] = status.trim();
    }
    if (competition != null && competition.trim().isNotEmpty) {
      query['competition'] = competition.trim();
    }
    if (team != null && team.trim().isNotEmpty) {
      query['team'] = team.trim();
    }

    final uri = Uri.parse('$_baseUrl/api/v1/fixtures/')
        .replace(queryParameters: query);

    final res = await _client.get(uri).timeout(const Duration(seconds: 8));

    if (res.statusCode != 200) {
      throw Exception('Error HTTP ${res.statusCode} al cargar partidos');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map || decoded['matches'] is! List) {
      throw Exception('Respuesta inválida de partidos');
    }

    return (decoded['matches'] as List)
        .whereType()
        .map((item) => Match.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  String _uniqueKey(Match m) {
    if (m.id != null && m.id!.trim().isNotEmpty) {
      return 'id:${m.id!.trim()}';
    }
    if (m.matchUrl.trim().isNotEmpty) {
      return 'url:${m.matchUrl.trim()}';
    }
    return '${m.homeTeam}|${m.awayTeam}|${m.competition ?? ''}|${m.time ?? ''}';
  }

  Future<List<Match>> fetchCombinedMatches({
    String sport = 'football',
    String? date,
    bool includeFeaturedCompetitions = true,
  }) async {
    final merged = <Match>[];
    final seen = <String>{};

    void addAll(Iterable<Match> items) {
      for (final m in items) {
        if (seen.add(_uniqueKey(m))) {
          merged.add(m);
        }
      }
    }

    // 1) Consulta principal de la fecha seleccionada.
    final daily = await fetchMatches(sport: sport, limit: 250, date: date);
    addAll(daily);

    // 2) Refuerzo en paralelo de las grandes ligas (incluida Bundesliga) para la fecha.
    if (includeFeaturedCompetitions) {
      final futures = _topFiveSlugs.map((slug) async {
        try {
          return await fetchMatches(
            sport: sport,
            limit: 50,
            date: date,
            competition: slug,
          );
        } catch (_) {
          return <Match>[];
        }
      }).toList();

      final results = await Future.wait(futures);
      for (final list in results) {
        addAll(list);
      }
    }

    return merged;
  }

  List<CountryGroup> buildCountriesFromMatches(List<Match> matches) {
    final byCountry = <String, List<Match>>{};
    final slugs = <String, String>{};
    final logos = <String, String?>{};

    for (final m in matches) {
      final cName = (m.country != null && m.country!.trim().isNotEmpty)
          ? m.country!.trim()
          : 'Internacional';
      byCountry.putIfAbsent(cName, () => <Match>[]).add(m);
      slugs[cName] ??= (m.countrySlug ?? cName.toLowerCase());
      logos[cName] ??= m.countryLogo;
    }

    final result = <CountryGroup>[];
    byCountry.forEach((cName, cMatches) {
      final byComp = <String, List<Match>>{};
      final compSlugs = <String, String>{};
      final compLogos = <String, String?>{};

      for (final m in cMatches) {
        final name = (m.competition != null && m.competition!.trim().isNotEmpty)
            ? m.competition!.trim()
            : 'Competición';
        byComp.putIfAbsent(name, () => <Match>[]).add(m);
        compSlugs[name] ??= (m.competitionSlug ?? name.toLowerCase());
        compLogos[name] ??= m.competitionLogo;
      }

      final comps = byComp.entries.map((entry) {
        return CompetitionInfo(
          name: entry.key,
          slug: compSlugs[entry.key] ?? '',
          country: cName,
          logo: compLogos[entry.key],
          matches: entry.value,
        );
      }).toList()..sort((a, b) => a.name.compareTo(b.name));

      result.add(
        CountryGroup(
          name: cName,
          slug: slugs[cName] ?? '',
          logo: logos[cName],
          competitions: comps,
        ),
      );
    });

    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  Future<List<CountryGroup>> fetchCountriesWithCompetitions({
    String sport = 'football',
    String? date,
    bool includeFeaturedCompetitions = true,
  }) async {
    final matches = await fetchCombinedMatches(
      sport: sport,
      date: date,
      includeFeaturedCompetitions: includeFeaturedCompetitions,
    );
    return buildCountriesFromMatches(matches);
  }

  Future searchEntities({
    required String query,
    String sport = 'football',
    int limit = 15,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v1/search/').replace(
      queryParameters: {
        'q': query.trim(),
        'sport': sport,
        'limit': limit.toString(),
      },
    );
    final res = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Error HTTP ${res.statusCode} en búsqueda');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) {
      throw Exception('Formato inesperado en búsqueda');
    }
    return decoded;
  }

  Future fetchMatchDetailRaw({
    required String slug,
    String sport = 'football',
  }) async {
    final uri = Uri.parse('$_baseUrl/api/v1/match/')
        .replace(queryParameters: {'sport': sport, 'slug': slug});
    final res = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Error HTTP ${res.statusCode} al cargar detalle');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) {
      throw Exception('Formato inesperado en detalle');
    }
    return decoded;
  }
}

// Combino la consulta diaria con consultas en paralelo de las cinco grandes ligas para evitar que queden partidos fuera por el límite de resultados o por el volumen de categorías menores.
// Duplico los partidos por id, URL o clave compuesta para no repetir encuentros al mezclar respuestas de distintos endpoints.
// Aisló cada petición secundaria con try/catch dentro de Future.wait para que si falla una liga puntual no se rompa la carga general.

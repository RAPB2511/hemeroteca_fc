import 'match.dart';

class CompetitionInfo {
  const CompetitionInfo({
    required this.name,
    required this.slug,
    required this.country,
    this.logo,
    this.matches = const <Match>[],
  });

  final String name;
  final String slug;
  final String country;
  final String? logo;
  final List<Match> matches;
}

class CountryGroup {
  const CountryGroup({
    required this.name,
    required this.slug,
    this.logo,
    this.competitions = const <CompetitionInfo>[],
  });

  final String name;
  final String slug;
  final String? logo;
  final List<CompetitionInfo> competitions;
}
// Agrupo competiciones y partidos bajo cada país para facilitar las vistas jerárquicas y de exploración.

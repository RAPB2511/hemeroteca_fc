class Match {
  const Match({
    required this.homeTeam,
    required this.awayTeam,
    required this.matchUrl,
    this.id,
    this.homeLogo,
    this.awayLogo,
    this.homeScore,
    this.awayScore,
    this.status,
    this.statusText,
    this.liveMinute,
    this.time,
    this.competition,
    this.competitionSlug,
    this.competitionLogo,
    this.country,
    this.countrySlug,
    this.countryLogo,
    this.round,
  });

  final String homeTeam;
  final String awayTeam;
  final String matchUrl;
  final String? id;
  final String? homeLogo;
  final String? awayLogo;
  final int? homeScore;
  final int? awayScore;
  final String? status;
  final String? statusText;
  final String? liveMinute;
  final String? time;
  final String? competition;
  final String? competitionSlug;
  final String? competitionLogo;
  final String? country;
  final String? countrySlug;
  final String? countryLogo;
  final String? round;

  factory Match.fromJson(Map<String, dynamic> json) {
    final homeScoreRaw = json['home_score'];
    final awayScoreRaw = json['away_score'];

    return Match(
      homeTeam: (json['home'] ?? json['home_team'] ?? 'Equipo local')
          .toString(),
      awayTeam: (json['away'] ?? json['away_team'] ?? 'Equipo visitante')
          .toString(),
      matchUrl: (json['url'] ?? '').toString(),
      id: json['id']?.toString(),
      homeLogo: json['home_logo']?.toString(),
      awayLogo: json['away_logo']?.toString(),
      homeScore: homeScoreRaw is int
          ? homeScoreRaw
          : int.tryParse('${homeScoreRaw ?? ''}'),
      awayScore: awayScoreRaw is int
          ? awayScoreRaw
          : int.tryParse('${awayScoreRaw ?? ''}'),
      status: json['status']?.toString(),
      statusText: json['status_text']?.toString(),
      liveMinute: json['live_minute']?.toString(),
      time: json['time']?.toString(),
      competition: json['competition']?.toString(),
      competitionSlug: json['competition_slug']?.toString(),
      competitionLogo: json['competition_logo']?.toString(),
      country: json['country']?.toString(),
      countrySlug: json['country_slug']?.toString(),
      countryLogo: json['country_logo']?.toString(),
      round: json['round']?.toString(),
    );
  }
}
// Represento cada partido con estado, marcador, minuto en directo y datos de competición para unificar la lectura desde la API.

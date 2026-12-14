import 'match.dart';

class MatchIncident {
  const MatchIncident({
    required this.minute,
    required this.type,
    required this.side,
    this.player,
    this.playerIn,
    this.playerOut,
    this.isGoal = false,
  });

  final int? minute;
  final String type;
  final String side;
  final String? player;
  final String? playerIn;
  final String? playerOut;
  final bool isGoal;

  factory MatchIncident.fromJson(Map<String, dynamic> json) {
    return MatchIncident(
      minute: json['time'] is int
          ? json['time'] as int
          : int.tryParse('${json['time'] ?? ''}'),
      type: (json['type'] ?? '').toString(),
      side: (json['side'] ?? '').toString(),
      player: json['player']?.toString(),
      playerIn: json['player_in']?.toString(),
      playerOut: json['player_out']?.toString(),
      isGoal: json['is_goal'] == true,
    );
  }
}

class MatchPlayer {
  const MatchPlayer({
    required this.name,
    this.number,
    this.position,
    this.captain = false,
  });

  final String name;
  final int? number;
  final String? position;
  final bool captain;

  factory MatchPlayer.fromJson(Map<String, dynamic> json) {
    return MatchPlayer(
      name: (json['name'] ?? '').toString(),
      number: json['number'] is int
          ? json['number'] as int
          : int.tryParse('${json['number'] ?? ''}'),
      position: json['position']?.toString(),
      captain: json['captain'] == true,
    );
  }
}

class MatchDetail {
  const MatchDetail({
    required this.homeTeam,
    required this.awayTeam,
    required this.matchUrl,
    this.id,
    this.homeTeamId,
    this.awayTeamId,
    this.homeLogo,
    this.awayLogo,
    this.homeScore,
    this.awayScore,
    this.homeHtScore,
    this.awayHtScore,
    this.status,
    this.statusText,
    this.liveMinute,
    this.time,
    this.competition,
    this.country,
    this.round,
    this.referee,
    this.homeFormation,
    this.awayFormation,
    this.incidents = const <MatchIncident>[],
    this.homeXi = const <MatchPlayer>[],
    this.awayXi = const <MatchPlayer>[],
  });

  final String homeTeam;
  final String awayTeam;
  final String matchUrl;
  final String? id;
  final String? homeTeamId;
  final String? awayTeamId;
  final String? homeLogo;
  final String? awayLogo;
  final int? homeScore;
  final int? awayScore;
  final int? homeHtScore;
  final int? awayHtScore;
  final String? status;
  final String? statusText;
  final String? liveMinute;
  final String? time;
  final String? competition;
  final String? country;
  final String? round;
  final String? referee;
  final String? homeFormation;
  final String? awayFormation;
  final List<MatchIncident> incidents;
  final List<MatchPlayer> homeXi;
  final List<MatchPlayer> awayXi;

  static String? _extractTeamId(
    Map<String, dynamic> source,
    List<String> keys,
  ) {
    for (final key in keys) {
      final val = source[key];
      if (val != null) {
        final str = val.toString().trim();
        if (str.isNotEmpty && str != 'null') {
          return str;
        }
      }
    }
    return null;
  }

  static List<T> _parseItems<T>(
    dynamic rawList,
    T Function(Map<String, dynamic>) builder,
  ) {
    if (rawList is! List) {
      return <T>[];
    }
    final result = <T>[];
    for (final item in rawList) {
      if (item is Map<String, dynamic>) {
        result.add(builder(item));
      }
    }
    return result;
  }

  factory MatchDetail.fromJson(
    Map<String, dynamic> json, {
    Match? fallbackMatch,
  }) {
    final source = json['match'] is Map<String, dynamic>
        ? json['match'] as Map<String, dynamic>
        : json;

    final homeRaw =
        source['home'] ?? source['home_team'] ?? fallbackMatch?.homeTeam;
    final awayRaw =
        source['away'] ?? source['away_team'] ?? fallbackMatch?.awayTeam;

    final homeIdParsed = _extractTeamId(source, const [
      'home_id',
      'home_team_id',
      'homeTeamId',
    ]);
    final awayIdParsed = _extractTeamId(source, const [
      'away_id',
      'away_team_id',
      'awayTeamId',
    ]);

    final homeScoreRaw = source['home_score'] ?? fallbackMatch?.homeScore;
    final awayScoreRaw = source['away_score'] ?? fallbackMatch?.awayScore;
    final homeHtRaw = source['home_ht_score'];
    final awayHtRaw = source['away_ht_score'];

    final lineups = source['lineups'] is Map<String, dynamic>
        ? source['lineups'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return MatchDetail(
      homeTeam: (homeRaw ?? 'Equipo local').toString(),
      awayTeam: (awayRaw ?? 'Equipo visitante').toString(),
      matchUrl: (source['url'] ?? fallbackMatch?.matchUrl ?? '').toString(),
      id: source['id']?.toString(),
      homeTeamId: homeIdParsed,
      awayTeamId: awayIdParsed,
      homeLogo: (source['home_logo'] ?? fallbackMatch?.homeLogo)?.toString(),
      awayLogo: (source['away_logo'] ?? fallbackMatch?.awayLogo)?.toString(),
      homeScore: homeScoreRaw is int
          ? homeScoreRaw
          : int.tryParse('${homeScoreRaw ?? ''}'),
      awayScore: awayScoreRaw is int
          ? awayScoreRaw
          : int.tryParse('${awayScoreRaw ?? ''}'),
      homeHtScore: homeHtRaw is int
          ? homeHtRaw
          : int.tryParse('${homeHtRaw ?? ''}'),
      awayHtScore: awayHtRaw is int
          ? awayHtRaw
          : int.tryParse('${awayHtRaw ?? ''}'),
      status: (source['status'] ?? fallbackMatch?.status)?.toString(),
      statusText: (source['status_text'] ?? fallbackMatch?.statusText)
          ?.toString(),
      liveMinute: (source['live_minute'] ?? fallbackMatch?.liveMinute)
          ?.toString(),
      time: (source['time'] ?? fallbackMatch?.time)?.toString(),
      competition: (source['competition'] ?? fallbackMatch?.competition)
          ?.toString(),
      country: (source['country'] ?? fallbackMatch?.country)?.toString(),
      round: source['round']?.toString(),
      referee: source['referee']?.toString(),
      homeFormation: lineups['home_formation']?.toString(),
      awayFormation: lineups['away_formation']?.toString(),
      incidents: _parseItems<MatchIncident>(
        source['incidents'],
        MatchIncident.fromJson,
      ),
      homeXi: _parseItems<MatchPlayer>(
        lineups['home_xi'],
        MatchPlayer.fromJson,
      ),
      awayXi: _parseItems<MatchPlayer>(
        lineups['away_xi'],
        MatchPlayer.fromJson,
      ),
    );
  }
}
// Centralizo la información ampliada del encuentro para no sobrecargar el modelo básico de listado de partidos.

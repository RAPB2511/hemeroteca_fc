class Team {
  const Team({
    this.teamId,
    required this.teamName,
    this.shortName,
    this.teamIconUrl,
  });

  final int? teamId;
  final String teamName;
  final String? shortName;
  final String? teamIconUrl;

  factory Team.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const Team(teamName: 'Equipo');
    }
    return Team(
      teamId: json['teamId'] as int?,
      teamName:
          (json['teamName'] as String?) ??
          (json['shortName'] as String?) ??
          'Equipo',
      shortName: json['shortName'] as String?,
      teamIconUrl: json['teamIconUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'shortName': shortName,
      'teamIconUrl': teamIconUrl,
    };
  }
}
// Defino la estructura básica de equipo para reutilizar nombres y escudos sin duplicar campos.

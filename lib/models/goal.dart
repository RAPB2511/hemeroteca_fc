class Goal {
  const Goal({
    this.goalId,
    this.goalGetterName,
    this.matchMinute,
    this.scoreTeam1,
    this.scoreTeam2,
    this.isPenalty,
    this.isOwnGoal,
  });

  final int? goalId;
  final String? goalGetterName;
  final int? matchMinute;
  final int? scoreTeam1;
  final int? scoreTeam2;
  final bool? isPenalty;
  final bool? isOwnGoal;

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      goalId: json['goalID'] as int? ?? json['goalId'] as int?,
      goalGetterName: json['goalGetterName'] as String?,
      matchMinute: json['matchMinute'] as int?,
      scoreTeam1: json['scoreTeam1'] as int?,
      scoreTeam2: json['scoreTeam2'] as int?,
      isPenalty: json['isPenalty'] as bool?,
      isOwnGoal: json['isOwnGoal'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'goalID': goalId,
      'goalGetterName': goalGetterName,
      'matchMinute': matchMinute,
      'scoreTeam1': scoreTeam1,
      'scoreTeam2': scoreTeam2,
      'isPenalty': isPenalty,
      'isOwnGoal': isOwnGoal,
    };
  }

  @override
  String toString() {
    final scorer = (goalGetterName != null && goalGetterName!.trim().isNotEmpty)
        ? goalGetterName!
        : 'Gol';
    final minute = matchMinute != null ? " ($matchMinute')" : '';
    final score = (scoreTeam1 != null && scoreTeam2 != null)
        ? ' [$scoreTeam1 - $scoreTeam2]'
        : '';
    final tag = isOwnGoal == true
        ? ' (p.p.)'
        : (isPenalty == true ? ' (pen.)' : '');
    return '$scorer$minute$tag$score';
  }
}
// Modelo los datos de cada gol (autor, minuto y equipo) para mostrar los eventos del partido de forma estructurada.

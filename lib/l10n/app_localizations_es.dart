// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Hemeroteca FC';

  @override
  String get navHome => 'Inicio';

  @override
  String get navFavorites => 'Favoritos';

  @override
  String get navQuiz => 'Quiz';

  @override
  String get rankingTitle => 'Ranking';

  @override
  String get noRankingResults => 'Aún no hay resultados';

  @override
  String get guestBadge => 'Invitado';

  @override
  String pointsLabel(int points) {
    return '$points pts';
  }

  @override
  String correctCount(int correct, int total) {
    return 'Aciertos: $correct/$total';
  }

  @override
  String get nicknameDialogTitle => 'Apodo para el ranking';

  @override
  String get nicknameHint => 'Ej. mochifc';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get language => 'Idioma';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get favoritesEmpty => 'Todavía no tienes favoritos.';

  @override
  String filterAll(int count) {
    return 'Todos ($count)';
  }

  @override
  String get filterLeague => 'Liga';

  @override
  String get filterCompetition => 'Competición';

  @override
  String get filterTeam => 'Equipo';

  @override
  String get tabMatches => 'Partidos';

  @override
  String get tabChampionships => 'Campeonatos';

  @override
  String get todayLabel => 'Hoy';

  @override
  String get yesterdayLabel => 'Ayer';

  @override
  String get tomorrowLabel => 'Mañana';

  @override
  String get searchHint => 'Buscar equipo, liga o país...';

  @override
  String competitionsCount(int count) {
    return '$count campeonatos';
  }

  @override
  String matchKickoffTitle(String match) {
    return 'Empieza el partido · $match';
  }

  @override
  String matchGoalTitle(String match) {
    return '¡GOL! · $match';
  }

  @override
  String matchFullTimeTitle(String match) {
    return 'Final del partido · $match';
  }
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Catalan Valencian (`ca`).
class AppLocalizationsCa extends AppLocalizations {
  AppLocalizationsCa([String locale = 'ca']) : super(locale);

  @override
  String get appTitle => 'Hemeroteca FC';

  @override
  String get navHome => 'Inici';

  @override
  String get navFavorites => 'Preferits';

  @override
  String get navQuiz => 'Quiz';

  @override
  String get rankingTitle => 'Rànquing';

  @override
  String get noRankingResults => 'Encara no hi ha resultats';

  @override
  String get guestBadge => 'Convidat';

  @override
  String pointsLabel(int points) {
    return '$points pts';
  }

  @override
  String correctCount(int correct, int total) {
    return 'Encerts: $correct/$total';
  }

  @override
  String get nicknameDialogTitle => 'Àlies per al rànquing';

  @override
  String get nicknameHint => 'Ex. mochifc';

  @override
  String get cancel => 'Cancel·lar';

  @override
  String get save => 'Desar';

  @override
  String get language => 'Idioma';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get favoritesEmpty => 'Encara no tens preferits.';

  @override
  String filterAll(int count) {
    return 'Tots ($count)';
  }

  @override
  String get filterLeague => 'Lliga';

  @override
  String get filterCompetition => 'Competició';

  @override
  String get filterTeam => 'Equip';

  @override
  String get tabMatches => 'Partits';

  @override
  String get tabChampionships => 'Campionats';

  @override
  String get todayLabel => 'Avui';

  @override
  String get yesterdayLabel => 'Ahir';

  @override
  String get tomorrowLabel => 'Demà';

  @override
  String get searchHint => 'Cerca equip, lliga o país...';

  @override
  String competitionsCount(int count) {
    return '$count campionats';
  }

  @override
  String matchKickoffTitle(String match) {
    return 'Comença el partit · $match';
  }

  @override
  String matchGoalTitle(String match) {
    return '¡GOL! · $match';
  }

  @override
  String matchFullTimeTitle(String match) {
    return 'Final del partit · $match';
  }
}

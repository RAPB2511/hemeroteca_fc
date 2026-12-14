// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Hemeroteca FC';

  @override
  String get navHome => 'Home';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navQuiz => 'Quiz';

  @override
  String get rankingTitle => 'Ranking';

  @override
  String get noRankingResults => 'No results yet';

  @override
  String get guestBadge => 'Guest';

  @override
  String pointsLabel(int points) {
    return '$points pts';
  }

  @override
  String correctCount(int correct, int total) {
    return 'Correct: $correct/$total';
  }

  @override
  String get nicknameDialogTitle => 'Ranking nickname';

  @override
  String get nicknameHint => 'e.g. mochifc';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'System language';

  @override
  String get favoritesEmpty => 'You don\'t have any favorites yet.';

  @override
  String filterAll(int count) {
    return 'All ($count)';
  }

  @override
  String get filterLeague => 'League';

  @override
  String get filterCompetition => 'Competition';

  @override
  String get filterTeam => 'Team';

  @override
  String get tabMatches => 'Matches';

  @override
  String get tabChampionships => 'Competitions';

  @override
  String get todayLabel => 'Today';

  @override
  String get yesterdayLabel => 'Yesterday';

  @override
  String get tomorrowLabel => 'Tomorrow';

  @override
  String get searchHint => 'Search team, league or country...';

  @override
  String competitionsCount(int count) {
    return '$count competitions';
  }

  @override
  String matchKickoffTitle(String match) {
    return 'Kickoff · $match';
  }

  @override
  String matchGoalTitle(String match) {
    return 'GOAL! · $match';
  }

  @override
  String matchFullTimeTitle(String match) {
    return 'Full time · $match';
  }
}

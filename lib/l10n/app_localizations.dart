import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ca.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ca'),
    Locale('en'),
    Locale('es')
  ];

  /// Título de la aplicación
  ///
  /// In es, this message translates to:
  /// **'Hemeroteca FC'**
  String get appTitle;

  /// Etiqueta de la pestaña de inicio
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// Etiqueta de la pestaña de favoritos
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get navFavorites;

  /// Etiqueta de la pestaña de quiz
  ///
  /// In es, this message translates to:
  /// **'Quiz'**
  String get navQuiz;

  /// Título de la pantalla de ranking
  ///
  /// In es, this message translates to:
  /// **'Ranking'**
  String get rankingTitle;

  /// Mensaje cuando el ranking está vacío
  ///
  /// In es, this message translates to:
  /// **'Aún no hay resultados'**
  String get noRankingResults;

  /// Etiqueta para usuarios invitados
  ///
  /// In es, this message translates to:
  /// **'Invitado'**
  String get guestBadge;

  /// Etiqueta de puntuación
  ///
  /// In es, this message translates to:
  /// **'{points} pts'**
  String pointsLabel(int points);

  /// Contador de respuestas correctas
  ///
  /// In es, this message translates to:
  /// **'Aciertos: {correct}/{total}'**
  String correctCount(int correct, int total);

  /// Título del diálogo para cambiar el apodo
  ///
  /// In es, this message translates to:
  /// **'Apodo para el ranking'**
  String get nicknameDialogTitle;

  /// Texto de ayuda para el campo de apodo
  ///
  /// In es, this message translates to:
  /// **'Ej. mochifc'**
  String get nicknameHint;

  /// Botón cancelar
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// Botón guardar
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// Etiqueta de selección de idioma
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// Opción para usar el idioma del dispositivo
  ///
  /// In es, this message translates to:
  /// **'Idioma del sistema'**
  String get systemLanguage;

  /// Mensaje cuando no hay favoritos guardados
  ///
  /// In es, this message translates to:
  /// **'Todavía no tienes favoritos.'**
  String get favoritesEmpty;

  /// Filtro para mostrar todos los favoritos
  ///
  /// In es, this message translates to:
  /// **'Todos ({count})'**
  String filterAll(int count);

  /// Filtro de tipo liga
  ///
  /// In es, this message translates to:
  /// **'Liga'**
  String get filterLeague;

  /// Filtro de tipo competición
  ///
  /// In es, this message translates to:
  /// **'Competición'**
  String get filterCompetition;

  /// Filtro de tipo equipo
  ///
  /// In es, this message translates to:
  /// **'Equipo'**
  String get filterTeam;

  /// Pestaña de partidos
  ///
  /// In es, this message translates to:
  /// **'Partidos'**
  String get tabMatches;

  /// Pestaña de campeonatos
  ///
  /// In es, this message translates to:
  /// **'Campeonatos'**
  String get tabChampionships;

  /// Etiqueta para la fecha de hoy
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get todayLabel;

  /// Etiqueta para la fecha de ayer
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get yesterdayLabel;

  /// Etiqueta para la fecha de mañana
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get tomorrowLabel;

  /// Texto de ayuda en el buscador
  ///
  /// In es, this message translates to:
  /// **'Buscar equipo, liga o país...'**
  String get searchHint;

  /// Número de campeonatos de un país
  ///
  /// In es, this message translates to:
  /// **'{count} campeonatos'**
  String competitionsCount(int count);

  /// Título de alerta de inicio de partido
  ///
  /// In es, this message translates to:
  /// **'Empieza el partido · {match}'**
  String matchKickoffTitle(String match);

  /// Título de alerta de gol
  ///
  /// In es, this message translates to:
  /// **'¡GOL! · {match}'**
  String matchGoalTitle(String match);

  /// Título de alerta de final de partido
  ///
  /// In es, this message translates to:
  /// **'Final del partido · {match}'**
  String matchFullTimeTitle(String match);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ca', 'en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ca':
      return AppLocalizationsCa();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}

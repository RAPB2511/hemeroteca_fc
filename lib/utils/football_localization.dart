class FootballLocalization {
  static const List<String> continents = <String>[
    'Todos',
    'Europa',
    'América',
    'Asia',
    'África',
    'Oceanía',
    'Internacional',
  ];

  static const Map<String, String> _countryTranslations = <String, String>{
    'spain': 'España',
    'england': 'Inglaterra',
    'france': 'Francia',
    'germany': 'Alemania',
    'italy': 'Italia',
    'portugal': 'Portugal',
    'netherlands': 'Países Bajos',
    'belgium': 'Bélgica',
    'scotland': 'Escocia',
    'switzerland': 'Suiza',
    'austria': 'Austria',
    'poland': 'Polonia',
    'turkey': 'Turquía',
    'greece': 'Grecia',
    'croatia': 'Croacia',
    'serbia': 'Serbia',
    'romania': 'Rumanía',
    'hungary': 'Hungría',
    'czech republic': 'República Checa',
    'czechia': 'República Checa',
    'denmark': 'Dinamarca',
    'sweden': 'Suecia',
    'norway': 'Noruega',
    'finland': 'Finlandia',
    'ireland': 'Irlanda',
    'wales': 'Gales',
    'northern ireland': 'Irlanda del Norte',
    'ukraine': 'Ucrania',
    'russia': 'Rusia',
    'belarus': 'Bielorrusia',
    'cyprus': 'Chipre',
    'albania': 'Albania',
    'andorra': 'Andorra',
    'argentina': 'Argentina',
    'brazil': 'Brasil',
    'colombia': 'Colombia',
    'chile': 'Chile',
    'uruguay': 'Uruguay',
    'paraguay': 'Paraguay',
    'peru': 'Perú',
    'ecuador': 'Ecuador',
    'venezuela': 'Venezuela',
    'bolivia': 'Bolivia',
    'mexico': 'México',
    'usa': 'Estados Unidos',
    'united states': 'Estados Unidos',
    'canada': 'Canadá',
    'costa rica': 'Costa Rica',
    'honduras': 'Honduras',
    'panama': 'Panamá',
    'el salvador': 'El Salvador',
    'guatemala': 'Guatemala',
    'jamaica': 'Jamaica',
    'aruba': 'Aruba',
    'japan': 'Japón',
    'south korea': 'Corea del Sur',
    'china': 'China',
    'saudi arabia': 'Arabia Saudí',
    'qatar': 'Catar',
    'united arab emirates': 'Emiratos Árabes Unidos',
    'india': 'India',
    'iran': 'Irán',
    'iraq': 'Irak',
    'thailand': 'Tailandia',
    'vietnam': 'Vietnam',
    'indonesia': 'Indonesia',
    'malaysia': 'Malasia',
    'uzbekistan': 'Uzbekistán',
    'kazakhstan': 'Kazajistán',
    'azerbaijan': 'Azerbaiyán',
    'brunei': 'Brunéi',
    'morocco': 'Marruecos',
    'egypt': 'Egipto',
    'tunisia': 'Túnez',
    'algeria': 'Argelia',
    'nigeria': 'Nigeria',
    'senegal': 'Senegal',
    'ghana': 'Ghana',
    'cameroon': 'Camerún',
    'south africa': 'Sudáfrica',
    'ivory coast': 'Costa de Marfil',
    "cote d'ivoire": 'Costa de Marfil',
    'angola': 'Angola',
    'australia': 'Australia',
    'new zealand': 'Nueva Zelanda',
    'world': 'Internacional',
    'international': 'Internacional',
  };

  static const Map<String, String> _countryToContinent = <String, String>{
    'España': 'Europa',
    'Inglaterra': 'Europa',
    'Francia': 'Europa',
    'Alemania': 'Europa',
    'Italia': 'Europa',
    'Portugal': 'Europa',
    'Países Bajos': 'Europa',
    'Bélgica': 'Europa',
    'Escocia': 'Europa',
    'Suiza': 'Europa',
    'Austria': 'Europa',
    'Polonia': 'Europa',
    'Turquía': 'Europa',
    'Grecia': 'Europa',
    'Croacia': 'Europa',
    'Serbia': 'Europa',
    'Rumanía': 'Europa',
    'Hungría': 'Europa',
    'República Checa': 'Europa',
    'Dinamarca': 'Europa',
    'Suecia': 'Europa',
    'Noruega': 'Europa',
    'Finlandia': 'Europa',
    'Irlanda': 'Europa',
    'Gales': 'Europa',
    'Irlanda del Norte': 'Europa',
    'Ucrania': 'Europa',
    'Rusia': 'Europa',
    'Bielorrusia': 'Europa',
    'Chipre': 'Europa',
    'Albania': 'Europa',
    'Andorra': 'Europa',
    'Azerbaiyán': 'Europa',
    'Kazajistán': 'Europa',
    'Argentina': 'América',
    'Brasil': 'América',
    'Colombia': 'América',
    'Chile': 'América',
    'Uruguay': 'América',
    'Paraguay': 'América',
    'Perú': 'América',
    'Ecuador': 'América',
    'Venezuela': 'América',
    'Bolivia': 'América',
    'México': 'América',
    'Estados Unidos': 'América',
    'Canadá': 'América',
    'Costa Rica': 'América',
    'Honduras': 'América',
    'Panamá': 'América',
    'El Salvador': 'América',
    'Guatemala': 'América',
    'Jamaica': 'América',
    'Aruba': 'América',
    'Japón': 'Asia',
    'Corea del Sur': 'Asia',
    'China': 'Asia',
    'Arabia Saudí': 'Asia',
    'Catar': 'Asia',
    'Emiratos Árabes Unidos': 'Asia',
    'India': 'Asia',
    'Irán': 'Asia',
    'Irak': 'Asia',
    'Tailandia': 'Asia',
    'Vietnam': 'Asia',
    'Indonesia': 'Asia',
    'Malasia': 'Asia',
    'Uzbekistán': 'Asia',
    'Brunéi': 'Asia',
    'Marruecos': 'África',
    'Egipto': 'África',
    'Túnez': 'África',
    'Argelia': 'África',
    'Nigeria': 'África',
    'Senegal': 'África',
    'Ghana': 'África',
    'Camerún': 'África',
    'Sudáfrica': 'África',
    'Costa de Marfil': 'África',
    'Angola': 'África',
    'Australia': 'Oceanía',
    'Nueva Zelanda': 'Oceanía',
    'Internacional': 'Internacional',
  };

  static const List<String> _featuredCountriesOrder = <String>[
    'España',
    'Inglaterra',
    'Italia',
    'Alemania',
    'Francia',
    'Portugal',
    'Países Bajos',
    'Argentina',
    'Brasil',
    'México',
    'Internacional',
  ];

  static String localizeCountry(String rawName) {
    final clean = _fixSpelling(rawName.trim());
    final mapped = _countryTranslations[clean.toLowerCase()];
    if (mapped != null) {
      return mapped;
    }
    if (clean.isEmpty) {
      return 'Internacional';
    }
    return _capitalizeWords(clean);
  }

  static String localizeCompetition(String rawName, {String? countryName}) {
    final clean = _fixSpelling(rawName.trim());
    if (clean.isEmpty) {
      return 'Competición';
    }

    final lower = clean.toLowerCase();
    if (lower.contains('andorran') && lower.contains('divisi')) {
      return 'Primera División';
    }
    if (lower == 'laliga' || lower == 'la liga') {
      return 'LALIGA EA SPORTS';
    }
    if (lower == 'segunda division' || lower == 'la liga 2') {
      return 'LALIGA HYPERMOTION';
    }

    return _capitalizeWords(clean);
  }

  static String continentForCountry(String localizedCountry) {
    return _countryToContinent[localizedCountry] ?? 'Internacional';
  }

  static int priorityRank(String localizedCountry) {
    final idx = _featuredCountriesOrder.indexOf(localizedCountry);
    if (idx == -1) {
      return 999;
    }
    return idx;
  }

  static String _fixSpelling(String text) {
    return text
        .replaceAll(RegExp(r'\bdivisio\b', caseSensitive: false), 'División')
        .replaceAll(RegExp(r'\bdivision\b', caseSensitive: false), 'División')
        .replaceAll(
          RegExp(r'\bcopa del rey\b', caseSensitive: false),
          'Copa del Rey',
        )
        .replaceAll(
          RegExp(r'\bpremier league\b', caseSensitive: false),
          'Premier League',
        )
        .replaceAll(RegExp(r'\bserie a\b', caseSensitive: false), 'Serie A')
        .replaceAll(
          RegExp(r'\bbundesliga\b', caseSensitive: false),
          'Bundesliga',
        )
        .replaceAll(RegExp(r'\bligue 1\b', caseSensitive: false), 'Ligue 1')
        .replaceAll(
          RegExp(r'\bchampions league\b', caseSensitive: false),
          'UEFA Champions League',
        )
        .replaceAll(
          RegExp(r'\beuropa league\b', caseSensitive: false),
          'UEFA Europa League',
        );
  }

  static String _capitalizeWords(String text) {
    return text
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) {
          if (part.length <= 2 && part == part.toUpperCase()) {
            return part;
          }
          final first = part[0].toUpperCase();
          final rest = part.length > 1 ? part.substring(1) : '';
          return '$first$rest';
        })
        .join(' ');
  }
}
// Traduzco nombres de países y competiciones al español y asigno continentes desde un único punto.

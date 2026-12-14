import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/ranking_service.dart';
import '../styles/app_styles.dart';
import 'home_shell_screen.dart';
import 'ranking_screen.dart';

enum QuizQuestionType { multipleChoice, trueFalse, fillBlank }

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.type,
    required this.category,
    required this.prompt,
    required this.correctAnswer,
    this.options = const [],
    this.acceptedAnswers = const [],
    this.explanation = '',
  });

  final String id;
  final QuizQuestionType type;
  final String category;
  final String prompt;
  final String correctAnswer;
  final List<String> options;
  final List<String> acceptedAnswers;
  final String explanation;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] as String?) ?? 'multiple_choice';
    final QuizQuestionType parsedType;
    switch (rawType) {
      case 'true_false':
        parsedType = QuizQuestionType.trueFalse;
      case 'fill_blank':
        parsedType = QuizQuestionType.fillBlank;
      case 'multiple_choice':
      default:
        parsedType = QuizQuestionType.multipleChoice;
    }

    return QuizQuestion(
      id: (json['id'] as String?) ?? '',
      type: parsedType,
      category: (json['category'] as String?) ?? 'Fútbol',
      prompt: (json['prompt'] as String?) ?? '',
      correctAnswer: (json['correctAnswer'] as String?) ?? '',
      options: ((json['options'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      acceptedAnswers: ((json['acceptedAnswers'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      explanation: (json['explanation'] as String?) ?? '',
    );
  }
}

class _MatchRating {
  const _MatchRating({
    required this.rating,
    required this.badge,
    required this.summary,
  });

  final double rating;
  final String badge;
  final String summary;
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const int _pointsPerCorrect = 10;
  static const int _singleModeRoundSize = 20;
  static const int _allModesPerTypeCount = 10; // 10 x 3 = 30 preguntas
  static const String _prefGuestIdKey = 'hemeroteca_quiz_guest_id';

  final RankingService _rankingService = RankingService();
  final Random _random = Random();
  final TextEditingController _textController = TextEditingController();

  final List<QuizQuestion> _bankQuestions = _loadQuestionsSafe();
  List<QuizQuestion> _roundQuestions = const [];

  // Null = Todos los modos (30 preguntas: 10 A,B,C,D + 10 V/F + 10 Completar).
  QuizQuestionType? _selectedMode;

  int _currentIndex = 0;
  int _score = 0;
  int _points = 0;
  int _answeredCount = 0;
  bool _hasAnswered = false;
  bool? _isLastCorrect;
  String? _selectedOption;
  bool _roundCompleted = false;

  String? _sessionNickname;
  bool _declinedRankingThisSession = false;

  static String _modeKey(QuizQuestionType? mode) {
    if (mode == null) return 'all';
    switch (mode) {
      case QuizQuestionType.multipleChoice:
        return 'multiple_choice';
      case QuizQuestionType.trueFalse:
        return 'true_false';
      case QuizQuestionType.fillBlank:
        return 'fill_blank';
    }
  }

  String _accountTag(User? user) {
    if (user == null || user.isAnonymous) return 'INVITADO';
    final providers = user.providerData.map((p) => p.providerId).toList();
    if (providers.contains('google.com')) return 'GOOGLE';
    if (providers.contains('apple.com')) return 'APPLE';
    return 'CUENTA';
  }

  String _sessionScopeKey(User? user, String? guestId) {
    if (user != null && !user.isAnonymous) {
      return 'user_${user.uid}';
    }
    final cleanGuest = (guestId ?? '').trim();
    return cleanGuest.isNotEmpty ? 'guest_$cleanGuest' : 'guest_default';
  }

  static List<QuizQuestion> _loadQuestionsSafe() {
    try {
      final decoded = jsonDecode(_embeddedQuizJson) as Map<String, dynamic>;
      final rawList = (decoded['questions'] as List?) ?? const [];
      final parsed = rawList
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestion.fromJson)
          .where((q) => q.prompt.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    } catch (e) {
      debugPrint('Error parseando JSON del quiz: $e');
    }
    return const [
      QuizQuestion(
        id: 'fallback_1',
        type: QuizQuestionType.trueFalse,
        category: 'Reglamento',
        prompt:
            'Un partido oficial de fútbol profesional dura 90 minutos reglamentarios divididos en dos partes de 45 minutos.',
        correctAnswer: 'Verdadero',
        explanation:
            'Salvo prórroga o tanda de penaltis en eliminatorias, son dos partes de 45 minutos.',
      ),
    ];
  }

  static const String _embeddedQuizJson = '''
{
  "questions": [
    {"id":"mc_01","type":"multiple_choice","category":"Reglamento","prompt":"¿Cuántos jugadores de campo como máximo puede tener un equipo sobre el césped al inicio del partido (sin contar al portero)?","options":["A) 9","B) 10","C) 11","D) 12"],"correctAnswer":"B) 10","acceptedAnswers":[],"explanation":"Cada equipo empieza con 11 futbolistas en total: un portero y hasta 10 jugadores de campo."},
    {"id":"mc_02","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué competición enfrenta anualmente a los clubes de Europa en su torneo principal?","options":["A) Copa Libertadores","B) UEFA Champions League","C) Copa América","D) Copa Africana de Naciones"],"correctAnswer":"B) UEFA Champions League","acceptedAnswers":[],"explanation":"La UEFA Champions League es la máxima competición continental de clubes en Europa."},
    {"id":"mc_03","type":"multiple_choice","category":"Mundial","prompt":"¿Cada cuántos años se disputa habitualmente la Copa Mundial de la FIFA de selecciones absolutas?","options":["A) Cada 2 años","B) Cada 3 años","C) Cada 4 años","D) Cada 5 años"],"correctAnswer":"C) Cada 4 años","acceptedAnswers":[],"explanation":"El Mundial de selecciones se celebra cada cuatro años."},
    {"id":"mc_04","type":"multiple_choice","category":"Reglamento","prompt":"¿A qué distancia de la línea de gol se sitúa el punto de penalti en un campo reglamentario?","options":["A) 9 metros","B) 10 metros","C) 11 metros","D) 12 metros"],"correctAnswer":"C) 11 metros","acceptedAnswers":[],"explanation":"El punto penal está ubicado a 11 metros (12 yardas) de la portería."},
    {"id":"mc_05","type":"multiple_choice","category":"Reglamento","prompt":"¿Cuál es la duración reglamentaria de un partido de fútbol profesional?","options":["A) 60 minutos","B) 80 minutos","C) 90 minutos","D) 100 minutos"],"correctAnswer":"C) 90 minutos","acceptedAnswers":[],"explanation":"Se divide en dos tiempos de 45 minutos, más el tiempo añadido que decida el árbitro."},
    {"id":"mc_06","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué torneo reúne a las selecciones nacionales de Sudamérica?","options":["A) Eurocopa","B) Copa América","C) Copa Oro","D) Copa Asiática"],"correctAnswer":"B) Copa América","acceptedAnswers":[],"explanation":"La Copa América es el torneo de selecciones organizado por la CONMEBOL."},
    {"id":"mc_07","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué torneo enfrenta a las selecciones nacionales de Europa?","options":["A) Eurocopa","B) Copa Libertadores","C) Leagues Cup","D) Copa Confederaciones"],"correctAnswer":"A) Eurocopa","acceptedAnswers":[],"explanation":"La Eurocopa es el campeonato continental de selecciones organizado por la UEFA."},
    {"id":"mc_08","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué competición de clubes es la más prestigiosa de Sudamérica?","options":["A) Copa Sudamericana","B) Copa Libertadores","C) Recopa Sudamericana","D) Brasileirão"],"correctAnswer":"B) Copa Libertadores","acceptedAnswers":[],"explanation":"La Copa Libertadores reúne a los mejores clubes de Sudamérica."},
    {"id":"mc_09","type":"multiple_choice","category":"Reglamento","prompt":"¿Qué indica que un árbitro muestre la segunda tarjeta amarilla a un mismo jugador en el partido?","options":["A) Nada, solo queda avisado","B) Tarjeta roja y expulsión","C) Penalti automático","D) Cambio obligatorio sin expulsión"],"correctAnswer":"B) Tarjeta roja y expulsión","acceptedAnswers":[],"explanation":"Dos tarjetas amarillas equivalen a una tarjeta roja y la expulsión del terreno de juego."},
    {"id":"mc_10","type":"multiple_choice","category":"Táctica","prompt":"¿Qué posición suele ocupar el jugador conocido como 'enganche' o 'mediapunta'?","options":["A) Central derecho","B) Delantero centro","C) Entre el mediocampo y la delantera","D) Lateral izquierdo"],"correctAnswer":"C) Entre el mediocampo y la delantera","acceptedAnswers":[],"explanation":"Actúa por detrás del delantero para enlazar juego y asistir."},
    {"id":"mc_11","type":"multiple_choice","category":"Reglamento","prompt":"¿En qué acción NO se aplica la regla del fuera de juego?","options":["A) Un pase en profundidad","B) Un saque de banda","C) Un tiro libre indirecto","D) Un rechace del portero"],"correctAnswer":"B) Un saque de banda","acceptedAnswers":[],"explanation":"No existe fuera de juego al recibir directamente de un saque de banda, saque de esquina o saque de meta."},
    {"id":"mc_12","type":"multiple_choice","category":"Reglamento","prompt":"¿Cómo se reanuda el juego si el balón sale por la línea de fondo tocado por última vez por un defensor?","options":["A) Saque de puerta","B) Saque de esquina (córner)","C) Bote neutral","D) Tiro libre directo"],"correctAnswer":"B) Saque de esquina (córner)","acceptedAnswers":[],"explanation":"Si el último en tocar el balón en línea de meta es el equipo defensor, se concede córner al atacante."},
    {"id":"mc_13","type":"multiple_choice","category":"Reglamento","prompt":"¿Cómo se reanuda el juego si el balón sale por la línea de fondo tocado por última vez por un atacante?","options":["A) Saque de esquina","B) Saque de meta (puerta)","C) Penalti","D) Saque de banda"],"correctAnswer":"B) Saque de meta (puerta)","acceptedAnswers":[],"explanation":"Si el balón cruza la línea de meta impulsado por un atacante, saca el portero o un defensor desde el área de meta."},
    {"id":"mc_14","type":"multiple_choice","category":"LaLiga","prompt":"¿Cómo se denomina habitualmente la máxima categoría del fútbol profesional en España?","options":["A) Primeira Liga","B) LaLiga EA Sports","C) Serie A","D) Bundesliga"],"correctAnswer":"B) LaLiga EA Sports","acceptedAnswers":[],"explanation":"La primera división española se conoce popularmente como LaLiga."},
    {"id":"mc_15","type":"multiple_choice","category":"Inglaterra","prompt":"¿Cómo se llama la primera división del fútbol profesional en Inglaterra?","options":["A) EFL Championship","B) Premier League","C) League One","D) FA Cup"],"correctAnswer":"B) Premier League","acceptedAnswers":[],"explanation":"La Premier League es la máxima categoría de liga inglesa."},
    {"id":"mc_16","type":"multiple_choice","category":"Italia","prompt":"¿Cómo se llama la máxima categoría de liga de fútbol en Italia?","options":["A) Serie B","B) Serie A","C) Coppa Italia","D) Liga Calcio"],"correctAnswer":"B) Serie A","acceptedAnswers":[],"explanation":"La Serie A es la primera división del fútbol italiano."},
    {"id":"mc_17","type":"multiple_choice","category":"Alemania","prompt":"¿Cómo se llama la máxima categoría de liga en Alemania?","options":["A) 2. Bundesliga","B) Bundesliga","C) DFB-Pokal","D) Superliga Germana"],"correctAnswer":"B) Bundesliga","acceptedAnswers":[],"explanation":"La Bundesliga es la máxima categoría de liga en Alemania."},
    {"id":"mc_18","type":"multiple_choice","category":"Francia","prompt":"¿Cómo se llama la máxima categoría de liga de fútbol en Francia?","options":["A) Ligue 2","B) Ligue 1","C) Coupe de France","D) Liga Francesa"],"correctAnswer":"B) Ligue 1","acceptedAnswers":[],"explanation":"La Ligue 1 es la primera división francesa."},
    {"id":"mc_19","type":"multiple_choice","category":"Táctica","prompt":"¿Qué significa jugar con 'bloque bajo'?","options":["A) Presionar arriba en el área rival","B) Defender replegado cerca de tu propia área","C) Jugar sin portero","D) Ataques directos solo por las bandas"],"correctAnswer":"B) Defender replegado cerca de tu propia área","acceptedAnswers":[],"explanation":"El bloque bajo consiste en juntar líneas cerca de la portería propia para reducir espacios."},
    {"id":"mc_20","type":"multiple_choice","category":"Táctica","prompt":"¿Qué es una 'transición defensa-ataque'?","options":["A) El cambio de entrenador","B) El paso rápido de defender a atacar tras recuperar el balón","C) El calentamiento previo","D) La tanda de penaltis"],"correctAnswer":"B) El paso rápido de defender a atacar tras recuperar el balón","acceptedAnswers":[],"explanation":"Es la fase en la que un equipo pasa de estar replegado a buscar portería rival tras robar el balón."},
    {"id":"mc_21","type":"multiple_choice","category":"Historia","prompt":"¿Qué país ganó la primera Copa Mundial de la FIFA en 1930?","options":["A) Brasil","B) Uruguay","C) Italia","D) Argentina"],"correctAnswer":"B) Uruguay","acceptedAnswers":[],"explanation":"Uruguay organizó y ganó el primer Mundial en 1930 venciendo 4-2 a Argentina en la final."},
    {"id":"mc_22","type":"multiple_choice","category":"Historia","prompt":"¿Qué selección nacional es conocida como la 'Canarinha' o 'Verdeamarela'?","options":["A) Colombia","B) Brasil","C) Chile","D) Paraguay"],"correctAnswer":"B) Brasil","acceptedAnswers":[],"explanation":"La selección de Brasil es célebre por su camiseta amarilla con vivos verdes."},
    {"id":"mc_23","type":"multiple_choice","category":"Historia","prompt":"¿Qué selección nacional es conocida como la 'Albiceleste'?","options":["A) Uruguay","B) Argentina","C) Perú","D) Ecuador"],"correctAnswer":"B) Argentina","acceptedAnswers":[],"explanation":"Argentina viste camiseta a franjas celestes y blancas."},
    {"id":"mc_24","type":"multiple_choice","category":"Historia","prompt":"¿Qué selección nacional es conocida como la 'Azzurra'?","options":["A) Francia","B) Italia","C) Portugal","D) Grecia"],"correctAnswer":"B) Italia","acceptedAnswers":[],"explanation":"Italia recibe el apodo de la Azzurra por el color azul de su equipación."},
    {"id":"mc_25","type":"multiple_choice","category":"Historia","prompt":"¿Qué selección nacional es conocida como 'Les Bleus'?","options":["A) Bélgica","B) Francia","C) Suiza","D) Países Bajos"],"correctAnswer":"B) Francia","acceptedAnswers":[],"explanation":"La selección de Francia es conocida como Les Bleus por el azul de su camiseta."},
    {"id":"mc_26","type":"multiple_choice","category":"Reglamento","prompt":"¿Qué es un tiro libre indirecto?","options":["A) Puede entrar directo sin que nadie más lo toque","B) Necesita que otro jugador toque el balón antes de entrar para ser gol válido","C) Solo se lanza desde el córner","D) Se lanza sin barrera"],"correctAnswer":"B) Necesita que otro jugador toque el balón antes de entrar para ser gol válido","acceptedAnswers":[],"explanation":"En un tiro libre indirecto, si entra directo sin tocar a otro futbolista, se reanuda con saque de meta."},
    {"id":"mc_27","type":"multiple_choice","category":"Reglamento","prompt":"¿Qué es una 'cesión' al portero que implica tiro libre indirecto?","options":["A) Despejar con el pie hacia fuera","B) Que un compañero pase deliberadamente el balón al portero con el pie y este lo tome con las manos","C) Que el portero atrape un disparo rival","D) Un saque de banda largo"],"correctAnswer":"B) Que un compañero pase deliberadamente el balón al portero con el pie y este lo tome con las manos","acceptedAnswers":[],"explanation":"El portero no puede tocar con las manos un pase intencionado con el pie de su compañero."},
    {"id":"mc_28","type":"multiple_choice","category":"Reglamento","prompt":"¿Para qué sirve el sistema VAR en el fútbol moderno?","options":["A) Cronometrar el partido automáticamente","B) Asistir al árbitro principal en jugadas claras y obvias (goles, penaltis, rojas directas, confusión de identidad)","C) Decidir las sustituciones","D) Medir la velocidad del viento"],"correctAnswer":"B) Asistir al árbitro principal en jugadas claras y obvias (goles, penaltis, rojas directas, confusión de identidad)","acceptedAnswers":[],"explanation":"El VAR revisa incidencias determinantes para apoyar la decisión del árbitro en campo."},
    {"id":"mc_29","type":"multiple_choice","category":"Táctica","prompt":"¿Qué significa jugar con 'carrileros'?","options":["A) Dos delanteros centros fijos","B) Jugadores de banda con mucho recorrido defensivo y ofensivo","C) Tres porteros convocados","D) Un mediocentro defensivo único"],"correctAnswer":"B) Jugadores de banda con mucho recorrido defensivo y ofensivo","acceptedAnswers":[],"explanation":"El carrilero cubre toda la banda, apoyando en defensa y sumándose al ataque."},
    {"id":"mc_30","type":"multiple_choice","category":"Táctica","prompt":"¿Qué es un 'falso nueve'?","options":["A) Un portero que sube a rematar","B) Un delantero que retrocede a la mediapunta para generar superioridad y arrastrar centrales","C) Un defensa que juega de lateral","D) Un jugador expulsado"],"correctAnswer":"B) Un delantero que retrocede a la mediapunta para generar superioridad y arrastrar centrales","acceptedAnswers":[],"explanation":"El falso nueve baja a recibir entre líneas para abrir espacios a los extremos o llegadores."},
    {"id":"mc_31","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué competición europea es la segunda en importancia de clubes tras la Champions League?","options":["A) UEFA Europa League","B) Supercopa de Europa","C) Copa Intertoto","D) Recopa de Europa"],"correctAnswer":"A) UEFA Europa League","acceptedAnswers":[],"explanation":"La UEFA Europa League es el segundo torneo continental de clubes de la UEFA."},
    {"id":"mc_32","type":"multiple_choice","category":"Competiciones","prompt":"¿Qué competición europea de clubes se creó para dar mayor cabida a ligas de toda Europa como tercer nivel UEFA?","options":["A) UEFA Conference League","B) Copa de Ferias","C) Copa Latina","D) Copa Mitropa"],"correctAnswer":"A) UEFA Conference League","acceptedAnswers":[],"explanation":"La UEFA Conference League es la tercera competición continental organizada por la UEFA."},
    {"id":"mc_33","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es una 'vaselina' o 'cuchara'?","options":["A) Una entrada por detrás","B) Un golpeo suave por encima del portero","C) Un despeje de puños","D) Una falta táctica en el mediocampo"],"correctAnswer":"B) Un golpeo suave por encima del portero","acceptedAnswers":[],"explanation":"Consiste en picar el balón por arriba para superar la salida del guardameta."},
    {"id":"mc_34","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es un 'caño' o 'túnel'?","options":["A) Pasar el balón entre las piernas de un rival","B) Disparar al larguero","C) Despejar a córner","D) Pedir cambio"],"correctAnswer":"A) Pasar el balón entre las piernas de un rival","acceptedAnswers":[],"explanation":"Es hacer pasar el balón entre las piernas del contrario conservando la posesión."},
    {"id":"mc_35","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es una 'chilena'?","options":["A) Un pase atrás raso","B) Un remate acrobático de espaldas a la portería lanzando las piernas al aire","C) Un saque de banda con salto","D) Una parada con los pies"],"correctAnswer":"B) Un remate acrobático de espaldas a la portería lanzando las piernas al aire","acceptedAnswers":[],"explanation":"La chilena es una tijera aérea de espaldas a la portería para golpear el balón."},
    {"id":"mc_36","type":"multiple_choice","category":"Reglamento","prompt":"¿Dónde debe situarse el resto de jugadores (excepto el lanzador) al ejecutarse un penalti?","options":["A) Dentro del área grande","B) Fuera del área penal y a al menos 9,15 metros del punto penal","C) En el centro del campo","D) Detrás de la línea de gol"],"correctAnswer":"B) Fuera del área penal y a al menos 9,15 metros del punto penal","acceptedAnswers":[],"explanation":"Todos los futbolistas distintos al ejecutor y al portero deben estar fuera del área y detrás del punto penal."},
    {"id":"mc_37","type":"multiple_choice","category":"Reglamento","prompt":"¿Cuál es la distancia mínima de una barrera respecto al balón en un tiro libre?","options":["A) 5 metros","B) 7 metros","C) 9,15 metros (10 yardas)","D) 11 metros"],"correctAnswer":"C) 9,15 metros (10 yardas)","acceptedAnswers":[],"explanation":"La regla fija la distancia reglamentaria en 9,15 metros (10 yardas)."},
    {"id":"mc_38","type":"multiple_choice","category":"Reglamento","prompt":"¿Cuándo entra el balón completamente en juego en un saque de meta?","options":["A) En cuanto el portero lo toca","B) Cuando es pateado y se mueve claramente fuera del área penal","C) Cuando pasa del mediocampo","D) Cuando bota dos veces"],"correctAnswer":"B) Cuando es pateado y se mueve claramente fuera del área penal","acceptedAnswers":[],"explanation":"El balón está en juego una vez pateado y desplazado claramente fuera del área penal."},
    {"id":"mc_39","type":"multiple_choice","category":"Historia","prompt":"¿Qué selección nacional ha ganado más Copas Mundiales de la FIFA?","options":["A) Alemania","B) Italia","C) Brasil","D) Argentina"],"correctAnswer":"C) Brasil","acceptedAnswers":[],"explanation":"Brasil lidera el palmarés histórico de Copas del Mundo con 5 títulos."},
    {"id":"mc_40","type":"multiple_choice","category":"Historia","prompt":"¿En qué año ganó España su primera y única Copa Mundial de la FIFA?","options":["A) 2006","B) 2008","C) 2010","D) 2012"],"correctAnswer":"C) 2010","acceptedAnswers":[],"explanation":"España ganó el Mundial de Sudáfrica en 2010 ante Países Bajos."},
    {"id":"mc_41","type":"multiple_choice","category":"Historia","prompt":"¿En qué años consecutivos conquistó España la Eurocopa y el Mundial bajo un mismo ciclo dorado?","options":["A) 2004, 2006 y 2008","B) 2008, 2010 y 2012","C) 2012, 2014 y 2016","D) 2016, 2018 y 2021"],"correctAnswer":"B) 2008, 2010 y 2012","acceptedAnswers":[],"explanation":"España encadenó Eurocopa 2008, Mundial 2010 y Eurocopa 2012."},
    {"id":"mc_42","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es un 'hat-trick'?","options":["A) Tres tarjetas amarillas","B) Tres goles marcados por un mismo jugador en un partido","C) Tres cambios en un minuto","D) Tres postes en una jugada"],"correctAnswer":"B) Tres goles marcados por un mismo jugador en un partido","acceptedAnswers":[],"explanation":"Se habla de hat-trick cuando un futbolista anota tres goles en el mismo encuentro."},
    {"id":"mc_43","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es un 'doblete'?","options":["A) Dos goles marcados por un mismo jugador en un partido","B) Dos prórrogas seguidas","C) Dos penaltis fallados","D) Dos porteros en campo"],"correctAnswer":"A) Dos goles marcados por un mismo jugador en un partido","acceptedAnswers":[],"explanation":"Marcar dos goles en un mismo partido se conoce como doblete."},
    {"id":"mc_44","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué significa mantener la 'portería a cero'?","options":["A) No tirar a puerta","B) Terminar el partido sin encajar ningún gol","C) No hacer faltas","D) Jugar sin córners"],"correctAnswer":"B) Terminar el partido sin encajar ningún gol","acceptedAnswers":[],"explanation":"Un equipo deja la portería a cero cuando no recibe goles en el encuentro."},
    {"id":"mc_45","type":"multiple_choice","category":"Vocabulario","prompt":"¿Qué es un 'autogol' o 'gol en propia puerta'?","options":["A) Un gol de chilena","B) Un gol marcado en la portería del propio equipo","C) Un gol desde el centro del campo","D) Un gol anulado por el VAR"],"correctAnswer":"B) Un gol marcado en la portería del propio equipo","acceptedAnswers":[],"explanation":"Ocurre cuando un jugador introduce el balón en su propia portería."},
    {"id":"mc_46","type":"multiple_choice","category":"Táctica","prompt":"¿Qué es la 'presión tras pérdida'?","options":["A) Protestar al árbitro","B) Intentar recuperar el balón de inmediato en los primeros segundos tras perderlo","C) Tirar desde lejos sin mirar","D) Perder tiempo en el córner"],"correctAnswer":"B) Intentar recuperar el balón de inmediato en los primeros segundos tras perderlo","acceptedAnswers":[],"explanation":"Busca ahogar la salida rival justo al perder la posesión para evitar transiciones."},
    {"id":"mc_47","type":"multiple_choice","category":"Táctica","prompt":"¿Qué es un 'doble pivote'?","options":["A) Dos centrales muy altos","B) Dos mediocentros que comparten tareas de equilibrio y salida de balón","C) Dos extremos a pierna cambiada","D) Dos delanteros rápidos"],"correctAnswer":"B) Dos mediocentros que comparten tareas de equilibrio y salida de balón","acceptedAnswers":[],"explanation":"El doble pivote reparte el control del centro del campo entre dos mediocentros."},
    {"id":"mc_48","type":"multiple_choice","category":"Táctica","prompt":"¿Qué es jugar con un 'extremo a pierna cambiada'?","options":["A) Poner a un zurdo en la banda derecha o a un diestro en la izquierda","B) Cambiar las botas en el descanso","C) Jugar sin extremos","D) Cambiar de banda cada 5 minutos"],"correctAnswer":"A) Poner a un zurdo en la banda derecha o a un diestro en la izquierda","acceptedAnswers":[],"explanation":"Facilita trazar diagonales hacia dentro para disparar o filtrar pases con la pierna hábil."},
    {"id":"mc_49","type":"multiple_choice","category":"Reglamento","prompt":"¿Cuándo se considera que el balón ha salido del terreno de juego?","options":["A) Cuando roza la línea por encima","B) Cuando ha traspasado por completo la línea de banda o de meta, por tierra o por aire","C) Cuando lo toca un recogepelotas","D) Cuando pega en el palo"],"correctAnswer":"B) Cuando ha traspasado por completo la línea de banda o de meta, por tierra o por aire","acceptedAnswers":[],"explanation":"El balón debe rebasar íntegramente la línea, ya sea por el suelo o por el aire."},
    {"id":"mc_50","type":"multiple_choice","category":"Reglamento","prompt":"¿En qué consiste la regla de 'ventaja' que aplica el árbitro?","options":["A) Dar un gol por válido aunque haya falta","B) Dejar seguir el juego tras una infracción si el equipo afectado obtiene un beneficio táctico claro","C) Añadir 10 minutos siempre","D) Repetir un saque de banda"],"correctAnswer":"B) Dejar seguir el juego tras una infracción si el equipo afectado obtiene un beneficio táctico claro","acceptedAnswers":[],"explanation":"Si frenar el juego perjudica al equipo que sufrió la falta, el árbitro deja continuar."},

    {"id":"tf_01","type":"true_false","category":"Reglamento","prompt":"Un partido oficial de fútbol profesional dura 90 minutos reglamentarios divididos en dos partes de 45 minutos.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Salvo prórrogas o tandas de penaltis en eliminatorias, son dos partes de 45 minutos."},
    {"id":"tf_02","type":"true_false","category":"Reglamento","prompt":"Es posible marcar un gol válido directamente desde un saque de esquina (gol olímpico).","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Si el balón entra directo en la portería contraria desde el córner, el gol es válido."},
    {"id":"tf_03","type":"true_false","category":"Reglamento","prompt":"Un jugador está en posición de fuera de juego por el simple hecho de recibir un pase desde un saque de banda.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"No hay fuera de juego en un saque de banda."},
    {"id":"tf_04","type":"true_false","category":"Reglamento","prompt":"El portero puede sujetar el balón con las manos dentro de su propia área tras un pase intencionado con el pie de un compañero.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Es cesión sancionable con tiro libre indirecto a favor del equipo rival."},
    {"id":"tf_05","type":"true_false","category":"Reglamento","prompt":"Si el balón toca el poste o el larguero y vuelve al campo sin cruzar la línea de gol, el juego continúa.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Los postes y el larguero forman parte del marco y el balón sigue en juego si no cruza la línea."},
    {"id":"tf_06","type":"true_false","category":"Reglamento","prompt":"Un equipo puede quedarse en el campo con menos de 7 jugadores sin que se suspenda el partido.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Si un equipo tiene menos de 7 jugadores disponibles, el partido no puede iniciarse o continuarse."},
    {"id":"tf_07","type":"true_false","category":"Reglamento","prompt":"Una tarjeta roja directa implica la expulsión del jugador y la imposibilidad de ser sustituido.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"El equipo juega con un futbolista menos."},
    {"id":"tf_08","type":"true_false","category":"Reglamento","prompt":"En un lanzamiento de penalti, el portero debe tener al menos parte de un pie sobre o en línea con la línea de meta en el momento en que se patea el balón.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La regla exige contacto o alineación con la línea de gol al golpear el balón."},
    {"id":"tf_09","type":"true_false","category":"Reglamento","prompt":"Se puede marcar un gol directo desde un saque de meta en la portería rival.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Un saque de meta es un tiro libre directo y puede convertirse en gol si entra en la portería contraria."},
    {"id":"tf_10","type":"true_false","category":"Reglamento","prompt":"Si un jugador en fuera de juego no participa de forma activa en la jugada, no se sanciona la infracción.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Estar en posición de fuera de juego no es infracción si no interviene en el juego o interfiere a un rival."},
    {"id":"tf_11","type":"true_false","category":"Reglamento","prompt":"El tiempo añadido al final de cada parte compensa pérdidas de tiempo como lesiones, celebraciones o revisiones.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"El árbitro añade minutos al final de cada tiempo por las interrupciones."},
    {"id":"tf_12","type":"true_false","category":"Reglamento","prompt":"El área penal es la zona más pequeña frente a la portería donde el portero está protegido.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Esa es el área de meta (o área pequeña); el área penal es la zona más amplia donde se cometen los penaltis."},
    {"id":"tf_13","type":"true_false","category":"Reglamento","prompt":"Un tiro libre directo puede anotarse directamente contra el equipo adversario.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Si el balón entra directo en la portería rival desde un tiro libre directo, es gol."},
    {"id":"tf_14","type":"true_false","category":"Reglamento","prompt":"En un saque de banda el lanzador debe tener ambos pies en el suelo (sobre o detrás de la línea de banda) al lanzar.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Al soltar el balón, ambos pies deben estar en contacto con el suelo, sobre o detrás de la línea."},
    {"id":"tf_15","type":"true_false","category":"Reglamento","prompt":"Si un jugador comete mano accidental y inmediatamente marca gol con su equipo, ese gol es válido.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"No se concede un gol marcado con la mano o el brazo, ni siquiera de forma accidental."},
    {"id":"tf_16","type":"true_false","category":"Historia","prompt":"La Copa Mundial de la FIFA se ha disputado ininterrumpidamente cada cuatro años desde 1930 sin excepción alguna.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"No se celebró en 1942 ni en 1946 debido a la Segunda Guerra Mundial."},
    {"id":"tf_17","type":"true_false","category":"Historia","prompt":"Brasil ha ganado al menos cinco Copas Mundiales de la FIFA.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Brasil suma 5 títulos mundiales (1958, 1962, 1970, 1994 y 2002)."},
    {"id":"tf_18","type":"true_false","category":"Historia","prompt":"La Eurocopa de selecciones se disputa cada cuatro años.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La Eurocopa se celebra cada cuatro años."},
    {"id":"tf_19","type":"true_false","category":"Competiciones","prompt":"La UEFA Champions League es un torneo de selecciones nacionales.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Es una competición de clubes, no de selecciones."},
    {"id":"tf_20","type":"true_false","category":"Competiciones","prompt":"La Copa América es un torneo de selecciones nacionales de Sudamérica.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"En ella compiten las selecciones nacionales de la CONMEBOL (más invitadas en ocasiones)."},
    {"id":"tf_21","type":"true_false","category":"Competiciones","prompt":"La Premier League es la máxima categoría de fútbol en España.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"La Premier League pertenece a Inglaterra; en España es LaLiga."},
    {"id":"tf_22","type":"true_false","category":"Competiciones","prompt":"La Bundesliga es la primera división de fútbol de Alemania.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La Bundesliga es la máxima categoría del fútbol alemán."},
    {"id":"tf_23","type":"true_false","category":"Competiciones","prompt":"La Serie A es la máxima categoría de fútbol de Italia.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La Serie A es la primera división italiana."},
    {"id":"tf_24","type":"true_false","category":"Competiciones","prompt":"La Ligue 1 es la primera división de fútbol de Francia.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La Ligue 1 es la máxima categoría de liga en Francia."},
    {"id":"tf_25","type":"true_false","category":"Vocabulario","prompt":"Un 'hat-trick' significa que un jugador marca tres goles en un mismo partido.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Anotar tres goles en un encuentro se denomina hat-trick."},
    {"id":"tf_26","type":"true_false","category":"Vocabulario","prompt":"Un 'doblete' significa marcar cuatro goles en un partido.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Un doblete son dos goles; cuatro goles se suelen llamar póker."},
    {"id":"tf_27","type":"true_false","category":"Vocabulario","prompt":"Hacer un 'caño' consiste en pasar el balón entre las piernas de un rival.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Es pasar el balón entre las piernas del contrario."},
    {"id":"tf_28","type":"true_false","category":"Vocabulario","prompt":"Dejar la 'portería a cero' significa no haber encajado ningún gol en el partido.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Indica que el equipo mantuvo su arco imbatido."},
    {"id":"tf_29","type":"true_false","category":"Vocabulario","prompt":"Un 'autogol' suma un gol a favor del equipo que lo cometió.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Un autogol beneficia al equipo rival, no al que introduce el balón en su propia portería."},
    {"id":"tf_30","type":"true_false","category":"Vocabulario","prompt":"Una 'vaselina' busca elevar el balón por encima del portero.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Es un toque suave por alto para superar al guardameta."},
    {"id":"tf_31","type":"true_false","category":"Táctica","prompt":"En un sistema con cuatro defensas, dos centrales y dos laterales es una disposición habitual.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"La línea de cuatro defensores suele formarse con dos centrales y dos laterales/carrileros."},
    {"id":"tf_32","type":"true_false","category":"Táctica","prompt":"El 'bloque bajo' implica defender muy adelantado cerca del área rival.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"El bloque bajo implica replegarse y defender cerca de la propia portería."},
    {"id":"tf_33","type":"true_false","category":"Táctica","prompt":"Un 'falso nueve' es un delantero que baja a zonas intermedias para conectar con el juego.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Ayuda a generar superioridad en el centro del campo y arrastra marcas."},
    {"id":"tf_34","type":"true_false","category":"Táctica","prompt":"La 'presión alta' busca incomodar y robar el balón cerca de la portería contraria.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Consiste en presionar la salida de balón del rival en campo contrario."},
    {"id":"tf_35","type":"true_false","category":"Táctica","prompt":"Jugar a la contra suele aprovechar espacios a la espalda de una defensa adelantada.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Los contraataques buscan velocidad y verticalidad cuando el rival está desordenado."},
    {"id":"tf_36","type":"true_false","category":"Reglamento","prompt":"El árbitro puede mostrar tarjeta amarilla a un jugador por quitarse la camiseta al celebrar un gol.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Quitarse la camiseta o cubrirse la cabeza con ella en una celebración está sancionado con amarilla."},
    {"id":"tf_37","type":"true_false","category":"Reglamento","prompt":"Si el balón golpea al árbitro dentro del campo, siempre se detiene el juego y se lanza penalti.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"El juego se detiene con balón a tierra solo en supuestos concretos (como iniciar un ataque prometedor, entrar en gol o cambiar la posesión)."},
    {"id":"tf_38","type":"true_false","category":"Reglamento","prompt":"Los saques de banda se lanzan con ambas manos desde detrás y por encima de la cabeza.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Es una norma básica del saque de banda en fútbol."},
    {"id":"tf_39","type":"true_false","category":"Reglamento","prompt":"Un jugador suplente puede entrar al campo sin permiso del árbitro mientras el balón está en juego.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Para entrar o salir durante una sustitución se requiere autorización del árbitro."},
    {"id":"tf_40","type":"true_false","category":"Reglamento","prompt":"En una tanda de penaltis tras una eliminatoria, los goles anotados durante la tanda cuentan para el marcador final del partido.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Los penaltis de desempate determinan quién avanza o gana, pero no suman goles al resultado del partido."},
    {"id":"tf_41","type":"true_false","category":"Historia","prompt":"España ganó la Copa Mundial de la FIFA en 2010.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"España conquistó el Mundial en Sudáfrica 2010."},
    {"id":"tf_42","type":"true_false","category":"Historia","prompt":"Argentina ganó la Copa Mundial de la FIFA en 2022.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Argentina ganó el Mundial de Catar 2022."},
    {"id":"tf_43","type":"true_false","category":"Historia","prompt":"Francia ganó la Copa Mundial de la FIFA en 2018.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Francia se proclamó campeona del mundo en Rusia 2018."},
    {"id":"tf_44","type":"true_false","category":"Historia","prompt":"La Copa Mundial de la FIFA 2026 se organiza conjuntamente entre Canadá, Estados Unidos y México.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"El Mundial 2026 es sede conjunta de Canadá, Estados Unidos y México."},
    {"id":"tf_45","type":"true_false","category":"Competiciones","prompt":"La Copa Libertadores se disputa en Europa.","options":["Verdadero","Falso"],"correctAnswer":"Falso","acceptedAnswers":[],"explanation":"Es el torneo de clubes más importante de Sudamérica."},
    {"id":"tf_46","type":"true_false","category":"Competiciones","prompt":"La UEFA Europa League es una competición de clubes organizada por la UEFA.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Forma parte del sistema de competiciones europeas de clubes de la UEFA."},
    {"id":"tf_47","type":"true_false","category":"Vocabulario","prompt":"La 'prórroga' es el tiempo extra que se juega para desempatar cuando el reglamento lo prevé.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"En eliminatorias o finales donde no vale el empate, puede jugarse prórroga."},
    {"id":"tf_48","type":"true_false","category":"Vocabulario","prompt":"Un 'pichichi' en el fútbol español suele referirse al máximo goleador.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"El Trofeo Pichichi premia al máximo goleador del campeonato español."},
    {"id":"tf_49","type":"true_false","category":"Vocabulario","prompt":"Un 'zamora' en el fútbol español suele referirse al portero menos goleado.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"El Trofeo Zamora reconoce al guardameta con mejor coeficiente de goles encajados por partido."},
    {"id":"tf_50","type":"true_false","category":"Reglamento","prompt":"El balón oficial de un partido debe tener forma esférica y un perímetro dentro de los límites reglamentarios.","options":["Verdadero","Falso"],"correctAnswer":"Verdadero","acceptedAnswers":[],"explanation":"Las Reglas de Juego establecen la esfericidad y las dimensiones del balón."},

    {"id":"fb_01","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: La infracción sancionada desde los 11 metros dentro del área se llama ______.","options":[],"correctAnswer":"penalti","acceptedAnswers":["penalti","penalty","penal"],"explanation":"Se ejecuta desde el punto penal a 11 metros de la portería."},
    {"id":"fb_02","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: Un partido reglamentario consta de dos partes de 45 ______.","options":[],"correctAnswer":"minutos","acceptedAnswers":["minutos","min"],"explanation":"Dos mitades de 45 minutos suman 90 minutos reglamentarios."},
    {"id":"fb_03","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: El saque desde una de las esquinas del campo se llama saque de ______.","options":[],"correctAnswer":"esquina","acceptedAnswers":["esquina","corner","córner"],"explanation":"También se le conoce popularmente como córner."},
    {"id":"fb_04","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: La tarjeta de color ______ amonesta al jugador pero no lo expulsa por sí sola.","options":[],"correctAnswer":"amarilla","acceptedAnswers":["amarilla","amarillo"],"explanation":"La tarjeta amarilla supone una amonestación."},
    {"id":"fb_05","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: La tarjeta de color ______ indica expulsión del jugador.","options":[],"correctAnswer":"roja","acceptedAnswers":["roja","rojo"],"explanation":"La tarjeta roja significa expulsión."},
    {"id":"fb_06","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: El único jugador autorizado a tocar el balón con las manos dentro de su propia área es el ______.","options":[],"correctAnswer":"portero","acceptedAnswers":["portero","guardameta","arquero"],"explanation":"El portero puede usar las manos dentro de su área penal."},
    {"id":"fb_07","type":"fill_blank","category":"Reglamento","prompt":"Completa las palabras: El torneo de selecciones más importante del mundo es la ______ ______.","options":[],"correctAnswer":"Copa Mundial","acceptedAnswers":["copa mundial","mundial","copa del mundo","fifa world cup"],"explanation":"La Copa Mundial de la FIFA reúne a las selecciones clasificadas."},
    {"id":"fb_08","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Marcar tres goles en un mismo partido se llama ______.","options":[],"correctAnswer":"hat-trick","acceptedAnswers":["hat-trick","hat trick","hattrick","triplete"],"explanation":"Tres goles de un mismo futbolista en un encuentro."},
    {"id":"fb_09","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Marcar dos goles en un mismo partido se llama ______.","options":[],"correctAnswer":"doblete","acceptedAnswers":["doblete"],"explanation":"Anotar dos tantos en un partido."},
    {"id":"fb_10","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Pasar el balón entre las piernas de un rival se llama ______.","options":[],"correctAnswer":"caño","acceptedAnswers":["caño","tunel","túnel"],"explanation":"También se le llama túnel."},
    {"id":"fb_11","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Golpear el balón suavemente por encima del portero se llama ______.","options":[],"correctAnswer":"vaselina","acceptedAnswers":["vaselina","cuchara","picada"],"explanation":"El balón supera por alto al portero."},
    {"id":"fb_12","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Un remate acrobático de espaldas a la portería lanzando las piernas al aire se llama ______.","options":[],"correctAnswer":"chilena","acceptedAnswers":["chilena","bicicleta"],"explanation":"Remate acrobático de espaldas al arco."},
    {"id":"fb_13","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Un gol marcado en la propia portería se llama ______.","options":[],"correctAnswer":"autogol","acceptedAnswers":["autogol","gol en propia","gol en propia puerta","propia puerta"],"explanation":"El balón entra en la meta del propio equipo."},
    {"id":"fb_14","type":"fill_blank","category":"Vocabulario","prompt":"Completa las palabras: Terminar un partido sin recibir goles es dejar la ______ a ______.","options":[],"correctAnswer":"portería cero","acceptedAnswers":["porteria a cero","portería a cero","porteria cero","portería cero","arco en cero"],"explanation":"Implica no encajar ningún gol."},
    {"id":"fb_15","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: La máxima competición europea de clubes se llama UEFA ______ ______.","options":[],"correctAnswer":"Champions League","acceptedAnswers":["champions league","champions","liga de campeones"],"explanation":"La UEFA Champions League."},
    {"id":"fb_16","type":"fill_blank","category":"Competiciones","prompt":"Completa la palabra: La primera división del fútbol profesional en España se llama ______.","options":[],"correctAnswer":"LaLiga","acceptedAnswers":["laliga","la liga","liga espanola","liga española"],"explanation":"LaLiga es la máxima categoría de liga en España."},
    {"id":"fb_17","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: La máxima categoría de liga en Inglaterra se llama ______ ______.","options":[],"correctAnswer":"Premier League","acceptedAnswers":["premier league","premier"],"explanation":"La Premier League inglesa."},
    {"id":"fb_18","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: La máxima categoría de liga en Italia se llama ______ ______.","options":[],"correctAnswer":"Serie A","acceptedAnswers":["serie a","serie a italiana"],"explanation":"La Serie A de Italia."},
    {"id":"fb_19","type":"fill_blank","category":"Competiciones","prompt":"Completa la palabra: La máxima categoría de liga en Alemania se llama ______.","options":[],"correctAnswer":"Bundesliga","acceptedAnswers":["bundesliga"],"explanation":"La Bundesliga alemana."},
    {"id":"fb_20","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: La máxima categoría de liga en Francia se llama ______ ______.","options":[],"correctAnswer":"Ligue 1","acceptedAnswers":["ligue 1","ligue uno"],"explanation":"La Ligue 1 francesa."},
    {"id":"fb_21","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: El torneo de selecciones de Sudamérica se llama ______ ______.","options":[],"correctAnswer":"Copa América","acceptedAnswers":["copa america","copa américa"],"explanation":"La Copa América de la CONMEBOL."},
    {"id":"fb_22","type":"fill_blank","category":"Competiciones","prompt":"Completa la palabra: El torneo de selecciones nacionales de Europa se llama ______.","options":[],"correctAnswer":"Eurocopa","acceptedAnswers":["eurocopa","euro"],"explanation":"La Eurocopa de la UEFA."},
    {"id":"fb_23","type":"fill_blank","category":"Competiciones","prompt":"Completa las palabras: El principal torneo de clubes de Sudamérica se llama Copa ______.","options":[],"correctAnswer":"Libertadores","acceptedAnswers":["libertadores","copa libertadores"],"explanation":"La Copa Libertadores."},
    {"id":"fb_24","type":"fill_blank","category":"Reglamento","prompt":"Completa las palabras: El sistema de asistencia arbitral por vídeo se conoce por las siglas ______.","options":[],"correctAnswer":"VAR","acceptedAnswers":["var"],"explanation":"Video Assistant Referee (VAR)."},
    {"id":"fb_25","type":"fill_blank","category":"Reglamento","prompt":"Completa las palabras: Cuando un atacante está adelantado respecto al penúltimo rival y al balón al recibir el pase, incurre en ______ de ______.","options":[],"correctAnswer":"fuera juego","acceptedAnswers":["fuera de juego","fuera juego","orsay","offside"],"explanation":"Fuera de juego."},
    {"id":"fb_26","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: Cuando el balón sale por un lateral del campo se reanuda con saque de ______.","options":[],"correctAnswer":"banda","acceptedAnswers":["banda","lateral"],"explanation":"Saque de banda."},
    {"id":"fb_27","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: El tiempo extra que se juega tras los 90 minutos en ciertas eliminatorias se llama ______.","options":[],"correctAnswer":"prórroga","acceptedAnswers":["prorroga","prórroga","tiempo extra","alargue"],"explanation":"Prórroga."},
    {"id":"fb_28","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: La definición por tiros desde el punto penal tras un empate se llama ______.","options":[],"correctAnswer":"penaltis","acceptedAnswers":["penaltis","tanda de penaltis","penales"],"explanation":"Tanda de penaltis."},
    {"id":"fb_29","type":"fill_blank","category":"Táctica","prompt":"Completa la palabra: El futbolista que dirige el juego y organiza la posesión en el centro del campo es el ______.","options":[],"correctAnswer":"mediocentro","acceptedAnswers":["mediocentro","pivote","volante","mediocampista"],"explanation":"Mediocentro / pivote."},
    {"id":"fb_30","type":"fill_blank","category":"Táctica","prompt":"Completa la palabra: El futbolista que juega pegado a la línea de banda en ataque se llama ______.","options":[],"correctAnswer":"extremo","acceptedAnswers":["extremo","carrilero","interior"],"explanation":"Extremo."},
    {"id":"fb_31","type":"fill_blank","category":"Táctica","prompt":"Completa las palabras: Jugar con dos mediocentros de contención o equilibrio se llama doble ______.","options":[],"correctAnswer":"pivote","acceptedAnswers":["pivote","doble pivote"],"explanation":"Doble pivote."},
    {"id":"fb_32","type":"fill_blank","category":"Táctica","prompt":"Completa las palabras: Salir rápido atacando tras defender replegado se llama a la ______.","options":[],"correctAnswer":"contra","acceptedAnswers":["contra","contraataque","contragolpe"],"explanation":"Contraataque / a la contra."},
    {"id":"fb_33","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El último pase que deja a un compañero en posición de marcar se llama ______.","options":[],"correctAnswer":"asistencia","acceptedAnswers":["asistencia","pase gol"],"explanation":"Asistencia."},
    {"id":"fb_34","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El palo horizontal superior de la portería se llama ______.","options":[],"correctAnswer":"larguero","acceptedAnswers":["larguero","travesano","travesaño"],"explanation":"Larguero o travesaño."},
    {"id":"fb_35","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: La red que cubre el armazón de la portería se llama ______.","options":[],"correctAnswer":"red","acceptedAnswers":["red","malla"],"explanation":"La red de la portería."},
    {"id":"fb_36","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El terreno cubierto de hierba donde se juega el partido se llama ______.","options":[],"correctAnswer":"césped","acceptedAnswers":["cesped","césped","campo","cancha"],"explanation":"Césped o terreno de juego."},
    {"id":"fb_37","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: La persona encargada de aplicar las reglas durante el partido es el ______.","options":[],"correctAnswer":"árbitro","acceptedAnswers":["arbitro","árbitro","referi","réferi"],"explanation":"El árbitro."},
    {"id":"fb_38","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El capitán o referente que lidera al equipo en el campo es el ______.","options":[],"correctAnswer":"capitán","acceptedAnswers":["capitan","capitán"],"explanation":"El capitán del equipo."},
    {"id":"fb_39","type":"fill_blank","category":"Historia","prompt":"Completa el país: Uruguay ganó la primera Copa Mundial en el año 1930 en ______.","options":[],"correctAnswer":"Uruguay","acceptedAnswers":["uruguay"],"explanation":"Uruguay ganó aquel primer Mundial."},
    {"id":"fb_40","type":"fill_blank","category":"Historia","prompt":"Completa el país: La selección pentacampeona del mundo (5 Mundiales) es ______.","options":[],"correctAnswer":"Brasil","acceptedAnswers":["brasil","brazil"],"explanation":"Brasil tiene 5 Copas del Mundo."},
    {"id":"fb_41","type":"fill_blank","category":"Historia","prompt":"Completa el país: España ganó su primer Mundial en el año 2010 en ______.","options":[],"correctAnswer":"Sudáfrica","acceptedAnswers":["sudafrica","sudáfrica","south africa"],"explanation":"El Mundial 2010 se disputó en Sudáfrica."},
    {"id":"fb_42","type":"fill_blank","category":"Historia","prompt":"Completa la palabra: El trofeo individual anual otorgado al mejor futbolista según France Football es el Balón de ______.","options":[],"correctAnswer":"Oro","acceptedAnswers":["oro","balon de oro","balón de oro"],"explanation":"Balón de Oro."},
    {"id":"fb_43","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El golpeo seco y potente con el empeine se suele llamar ______.","options":[],"correctAnswer":"zambombazo","acceptedAnswers":["zambombazo","cañonazo","disparo","chut"],"explanation":"Disparo / chut potente."},
    {"id":"fb_44","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El movimiento para esquivar a un rival y dejarlo atrás se llama ______.","options":[],"correctAnswer":"regate","acceptedAnswers":["regate","drible","recorte","finta"],"explanation":"Regate o finta."},
    {"id":"fb_45","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Enviar el balón desde la banda hacia el área se llama ______.","options":[],"correctAnswer":"centro","acceptedAnswers":["centro","centrar"],"explanation":"Centro al área."},
    {"id":"fb_46","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: Desviar o detener un balón que iba a portería el guardameta se llama ______.","options":[],"correctAnswer":"parada","acceptedAnswers":["parada","atajada","intercepcion","intercepción"],"explanation":"Parada / atajada del portero."},
    {"id":"fb_47","type":"fill_blank","category":"Reglamento","prompt":"Completa la palabra: El círculo central donde se realiza el saque inicial está en el ______ del campo.","options":[],"correctAnswer":"centro","acceptedAnswers":["centro","medio"],"explanation":"Centro del campo."},
    {"id":"fb_48","type":"fill_blank","category":"Reglamento","prompt":"Completa las palabras: El saque inicial que pone el balón en movimiento al comienzo de cada parte es el saque de ______.","options":[],"correctAnswer":"centro","acceptedAnswers":["centro","salida","inicio"],"explanation":"Saque de centro."},
    {"id":"fb_49","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El conjunto de partidos de un torneo o liga se llama ______.","options":[],"correctAnswer":"campeonato","acceptedAnswers":["campeonato","torneo","competicion","competición","liga"],"explanation":"Campeonato / competición."},
    {"id":"fb_50","type":"fill_blank","category":"Vocabulario","prompt":"Completa la palabra: El jugador con mayor puntuación o rendimiento destacado del encuentro es el ______.","options":[],"correctAnswer":"MVP","acceptedAnswers":["mvp","mejor jugador"],"explanation":"MVP (Most Valuable Player / mejor jugador del partido)."}
  ]
}
''';

  @override
  void initState() {
    super.initState();
    _loadSavedNickname();
    _buildRound(resetTotals: true);
  }

  Future<void> _loadSavedNickname() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    final guestId = prefs.getString(_prefGuestIdKey)?.trim();
    final scopeKey = _sessionScopeKey(user, guestId);
    final saved = prefs.getString('hemeroteca_nickname_$scopeKey')?.trim();
    if (!mounted) return;
    if (saved != null && saved.isNotEmpty) {
      setState(() => _sessionNickname = saved);
    }
  }

  List<QuizQuestion> _buildRoundListForMode(QuizQuestionType? mode) {
    if (mode != null) {
      final filtered = _bankQuestions.where((q) => q.type == mode).toList()
        ..shuffle(_random);
      return filtered.take(_singleModeRoundSize).toList();
    }

    final mc = _bankQuestions
        .where((q) => q.type == QuizQuestionType.multipleChoice)
        .toList()
      ..shuffle(_random);
    final tf = _bankQuestions
        .where((q) => q.type == QuizQuestionType.trueFalse)
        .toList()
      ..shuffle(_random);
    final fb = _bankQuestions
        .where((q) => q.type == QuizQuestionType.fillBlank)
        .toList()
      ..shuffle(_random);

    return <QuizQuestion>[
      ...mc.take(_allModesPerTypeCount),
      ...tf.take(_allModesPerTypeCount),
      ...fb.take(_allModesPerTypeCount),
    ]..shuffle(_random);
  }

  void _buildRound({required bool resetTotals}) {
    _roundQuestions = _buildRoundListForMode(_selectedMode);
    _currentIndex = 0;
    _hasAnswered = false;
    _isLastCorrect = null;
    _selectedOption = null;
    _roundCompleted = false;
    _textController.clear();
    if (resetTotals) {
      _score = 0;
      _points = 0;
      _answeredCount = 0;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String _normalizeText(String input) {
    final lower = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return lower
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u');
  }

  void _changeMode(QuizQuestionType? mode) {
    setState(() {
      _selectedMode = mode;
      _buildRound(resetTotals: true);
    });
  }

  _MatchRating _calculatePlayerRating() {
    final total = _roundQuestions.isEmpty ? 1 : _roundQuestions.length;
    final accuracy = _score / total;

    if (accuracy >= 0.90) {
      return const _MatchRating(
        rating: 9.5,
        badge: 'MVP del partido',
        summary:
            'Exhibición total sobre el césped: lectura de juego impecable y máxima puntería.',
      );
    }
    if (accuracy >= 0.75) {
      return const _MatchRating(
        rating: 8.2,
        badge: 'Titular indiscutible',
        summary:
            'Partido muy sólido, aportando equilibrio, acierto y criterio en las jugadas clave.',
      );
    }
    if (accuracy >= 0.60) {
      return const _MatchRating(
        rating: 7.0,
        badge: 'Cumplidor',
        summary:
            'Buen trabajo colectivo, con margen para afinar la precisión en los metros finales.',
      );
    }
    if (accuracy >= 0.40) {
      return const _MatchRating(
        rating: 5.5,
        badge: 'Aprobado apurado',
        summary:
            'Encuentro irregular, con destellos puntuales pero falto de continuidad.',
      );
    }
    return const _MatchRating(
      rating: 4.0,
      badge: 'Tarde para olvidar',
      summary:
          'Día difícil en el campo: toca revisar conceptos, entrenar más y volver a pedir balón.',
    );
  }

  Future<String> _getOrCreateGuestId(SharedPreferences prefs) async {
    final existing = prefs.getString(_prefGuestIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated =
        'guest_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(99999)}';
    await prefs.setString(_prefGuestIdKey, generated);
    return generated;
  }

  Future<String?> _promptNicknameDialog({String? initialValue}) async {
    if (!mounted) return null;
    final controller = TextEditingController(text: initialValue ?? '');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF4F9FF),
        title: const Text(
          'Apodo para el ranking',
          style: TextStyle(
            color: AppStyles.navyDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No hace falta registrarte: escribe un apodo para guardar tus puntos en la tabla.',
              style: TextStyle(color: Color(0xFF334E68), fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLength: 18,
              autofocus: true,
              style: const TextStyle(color: AppStyles.navyDark),
              decoration: InputDecoration(
                hintText: 'Ej. Crack_99',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onSubmitted: (val) => Navigator.pop(ctx, val.trim()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Jugar sin ranking'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppStyles.royalBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar apodo'),
          ),
        ],
      ),
    );

    final clean = result?.trim();
    if (clean == null || clean.isEmpty) return null;
    return clean;
  }

  Future<void> _editGuestNickname() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    final guestId = await _getOrCreateGuestId(prefs);
    final scopeKey = _sessionScopeKey(user, guestId);
    final tag = _accountTag(user);
    final current =
        _sessionNickname ?? prefs.getString('hemeroteca_nickname_$scopeKey');
    final newNick = await _promptNicknameDialog(initialValue: current);
    if (newNick == null || newNick.isEmpty) return;

    await prefs.setString('hemeroteca_nickname_$scopeKey', newNick);
    await prefs.setString('hemeroteca_account_tag_$scopeKey', tag);
    if (mounted) {
      setState(() {
        _sessionNickname = newNick;
        _declinedRankingThisSession = false;
      });
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('quiz_category_rankings')
          .where('uid', isEqualTo: guestId)
          .get();
      for (final doc in snap.docs) {
        await doc.reference.set({
          'nickname': newNick,
          'playerName': '$newNick · [$tag]',
          'accountTag': tag,
          'isGuest': true,
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Error actualizando apodo en Firestore: $e');
    }
  }

  Future<({String id, String name, String tag, bool isGuest})?>
      _resolveRankingIdentity({required bool askIfMissing}) async {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final guestId = await _getOrCreateGuestId(prefs);
    final scopeKey = _sessionScopeKey(user, guestId);
    final tag = _accountTag(user);

    if (user != null && !user.isAnonymous) {
      final savedNick =
          prefs.getString('hemeroteca_nickname_$scopeKey')?.trim();
      final displayName = user.displayName?.trim();
      final emailPrefix = user.email?.split('@').first.trim();
      final name = (savedNick != null && savedNick.isNotEmpty)
          ? savedNick
          : ((displayName != null && displayName.isNotEmpty)
              ? displayName
              : ((emailPrefix != null && emailPrefix.isNotEmpty)
                  ? emailPrefix
                  : 'Jugador'));
      return (id: user.uid, name: name, tag: tag, isGuest: false);
    }

    var nick = _sessionNickname ??
        prefs.getString('hemeroteca_nickname_$scopeKey')?.trim();

    if ((nick == null || nick.isEmpty) &&
        askIfMissing &&
        !_declinedRankingThisSession) {
      nick = await _promptNicknameDialog();
      if (nick != null && nick.isNotEmpty) {
        await prefs.setString('hemeroteca_nickname_$scopeKey', nick);
        await prefs.setString('hemeroteca_account_tag_$scopeKey', tag);
        if (mounted) {
          setState(() => _sessionNickname = nick);
        }
      } else {
        _declinedRankingThisSession = true;
      }
    }

    if (nick == null || nick.isEmpty) {
      return null;
    }

    return (id: guestId, name: nick, tag: tag, isGuest: true);
  }

  Future<void> _recordCategoryRanking({
    required QuizQuestionType? mode,
    required bool isCorrect,
  }) async {
    try {
      final identity = await _resolveRankingIdentity(askIfMissing: true);
      if (identity == null) return;

      final categoryKey = _modeKey(mode);
      final docRef = FirebaseFirestore.instance
          .collection('quiz_category_rankings')
          .doc('${identity.id}_$categoryKey');

      final snap = await docRef.get();
      final data = snap.data() ?? const <String, dynamic>{};
      final currentPoints = (data['points'] as num?)?.toInt() ?? 0;
      final currentCorrect = (data['correctAnswers'] as num?)?.toInt() ?? 0;
      final currentAnswered = (data['answeredCount'] as num?)?.toInt() ?? 0;

      await docRef.set({
        'uid': identity.id,
        'nickname': identity.name,
        'playerName': '${identity.name} · [${identity.tag}]',
        'accountTag': identity.tag,
        'isGuest': identity.isGuest,
        'category': categoryKey,
        'points': currentPoints + (isCorrect ? _pointsPerCorrect : 0),
        'correctAnswers': currentCorrect + (isCorrect ? 1 : 0),
        'answeredCount': currentAnswered + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error guardando ranking por categoría: $e');
    }
  }

  Future<void> _submitAnswer(String givenAnswer) async {
    if (_hasAnswered || _roundCompleted || _roundQuestions.isEmpty) return;

    final question = _roundQuestions[_currentIndex];
    bool isCorrect = false;

    if (question.type == QuizQuestionType.fillBlank) {
      final normalizedGiven = _normalizeText(givenAnswer);
      final candidates = <String>[
        question.correctAnswer,
        ...question.acceptedAnswers,
      ].map(_normalizeText).toList();
      isCorrect =
          normalizedGiven.isNotEmpty && candidates.contains(normalizedGiven);
    } else {
      isCorrect = givenAnswer == question.correctAnswer;
    }

    setState(() {
      _hasAnswered = true;
      _answeredCount += 1;
      _isLastCorrect = isCorrect;
      if (isCorrect) {
        _score += 1;
        _points += _pointsPerCorrect;
      }
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.isAnonymous) {
      try {
        await _rankingService.recordAnswerResult(
          isCorrect: isCorrect,
          pointsPerCorrect: _pointsPerCorrect,
        );
      } catch (e) {
        debugPrint('Error guardando ranking general: $e');
      }
    }

    await _recordCategoryRanking(mode: _selectedMode, isCorrect: isCorrect);
  }

  void _nextQuestion() {
    if (_roundQuestions.isEmpty) return;

    setState(() {
      if (_currentIndex + 1 < _roundQuestions.length) {
        _currentIndex += 1;
        _hasAnswered = false;
        _isLastCorrect = null;
        _selectedOption = null;
        _textController.clear();
      } else {
        _roundCompleted = true;
      }
    });
  }

  void _restartRound() {
    setState(() {
      _buildRound(resetTotals: true);
    });
  }

  String _modeLabel(QuizQuestionType type) {
    switch (type) {
      case QuizQuestionType.multipleChoice:
        return 'A, B, C, D';
      case QuizQuestionType.trueFalse:
        return 'Verdadero / Falso';
      case QuizQuestionType.fillBlank:
        return 'Completar';
    }
  }

  void _openRankingPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RankingScreen(initialCategoryKey: _modeKey(_selectedMode)),
      ),
    );
  }

  Widget _modeChipLabel(String text, bool selected) {
    return Text(
      text,
      style: TextStyle(
        color: selected ? Colors.white : AppStyles.navyDark,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildRoundSummaryCard() {
    final matchRating = _calculatePlayerRating();
    final total = _roundQuestions.length;
    final user = FirebaseAuth.instance.currentUser;
    final isGuestWithoutNick = (user == null || user.isAnonymous) &&
        (_sessionNickname == null || _sessionNickname!.isEmpty);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF4F9FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppStyles.royalBlue, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppStyles.royalBlue,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'ACTA DEL JUGADOR',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppStyles.navyDark,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      matchRating.badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppStyles.navyDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppStyles.royalBlue, width: 3),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      matchRating.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nota de partido: ${matchRating.rating.toStringAsFixed(1)} / 10',
                    style: const TextStyle(
                      color: AppStyles.navyDark,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aciertos en ronda: $_score de $total · $_points pts acumulados',
                    style: const TextStyle(
                      color: AppStyles.royalBlue,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Divider(height: 24, color: Color(0xFFC7DDF7)),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFC7DDF7)),
                    ),
                    child: Text(
                      matchRating.summary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppStyles.navyDark,
                        fontSize: 14.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (isGuestWithoutNick) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppStyles.navyDark,
                          side: const BorderSide(color: AppStyles.royalBlue),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _editGuestNickname,
                        icon: const Icon(Icons.emoji_events_outlined),
                        label: const Text(
                          'Poner apodo para entrar en el ranking',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppStyles.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _restartRound,
                      icon: const Icon(Icons.replay),
                      label: Text(
                        _selectedMode == null
                            ? 'Jugar otra ronda de 30 preguntas'
                            : 'Jugar otra ronda de 20 preguntas',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final questions = _roundQuestions;
    final currentQuestion =
        questions.isEmpty || _roundCompleted ? null : questions[_currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          tooltip: 'Abrir menú',
          onPressed: HomeShellScreen.openDrawer,
        ),
        title: const Text('Quiz Hemeroteca'),
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events),
            tooltip: 'Ver ranking',
            onPressed: _openRankingPage,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Nueva ronda',
            onPressed: _restartRound,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFFDCEBFF),
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: _modeChipLabel('Todos (30)', _selectedMode == null),
                    selected: _selectedMode == null,
                    selectedColor: AppStyles.royalBlue,
                    backgroundColor: Colors.white,
                    checkmarkColor: Colors.white,
                    onSelected: (_) => _changeMode(null),
                  ),
                ),
                for (final mode in QuizQuestionType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: _modeChipLabel(
                        '${_modeLabel(mode)} (20)',
                        _selectedMode == mode,
                      ),
                      selected: _selectedMode == mode,
                      selectedColor: AppStyles.royalBlue,
                      backgroundColor: Colors.white,
                      checkmarkColor: Colors.white,
                      onSelected: (_) => _changeMode(mode),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppStyles.royalBlue),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _roundCompleted
                        ? 'Ronda completada (${questions.length} preguntas)'
                        : 'Pregunta ${_currentIndex + 1} de ${questions.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppStyles.navyDark,
                    ),
                  ),
                  Text(
                    '$_points pts · $_score/$_answeredCount',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppStyles.royalBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _roundCompleted
                ? _buildRoundSummaryCard()
                : currentQuestion == null
                    ? const Center(
                        child: Text(
                          'No hay preguntas disponibles en este modo.',
                          style: TextStyle(color: AppStyles.navyDark),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F9FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppStyles.royalBlue,
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppStyles.royalBlue,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(12.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppStyles.navyDark,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        currentQuestion.category,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _modeLabel(currentQuestion.type),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFC7DDF7),
                                        ),
                                      ),
                                      child: Text(
                                        currentQuestion.prompt,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: AppStyles.navyDark,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                    const Divider(
                                      height: 24,
                                      color: Color(0xFFC7DDF7),
                                    ),
                                    if (currentQuestion.type ==
                                        QuizQuestionType.trueFalse) ...[
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppStyles.royalBlue,
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 14,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                              onPressed: _hasAnswered
                                                  ? null
                                                  : () {
                                                      _selectedOption =
                                                          'Verdadero';
                                                      _submitAnswer(
                                                          'Verdadero');
                                                    },
                                              child: const Text(
                                                'Verdadero',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppStyles.navyDark,
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  vertical: 14,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                              onPressed: _hasAnswered
                                                  ? null
                                                  : () {
                                                      _selectedOption = 'Falso';
                                                      _submitAnswer('Falso');
                                                    },
                                              child: const Text(
                                                'Falso',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (currentQuestion.type ==
                                        QuizQuestionType.multipleChoice) ...[
                                      for (final option
                                          in currentQuestion.options)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              alignment: Alignment.centerLeft,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 14,
                                              ),
                                              backgroundColor:
                                                  _selectedOption == option
                                                      ? const Color(0xFFDCEBFF)
                                                      : Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                  10,
                                                ),
                                              ),
                                              side: BorderSide(
                                                color: _selectedOption == option
                                                    ? AppStyles.royalBlue
                                                    : const Color(0xFFBBD4F2),
                                                width: _selectedOption == option
                                                    ? 1.8
                                                    : 1,
                                              ),
                                            ),
                                            onPressed: _hasAnswered
                                                ? null
                                                : () {
                                                    _selectedOption = option;
                                                    _submitAnswer(option);
                                                  },
                                            child: Text(
                                              option,
                                              style: const TextStyle(
                                                color: AppStyles.navyDark,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                    if (currentQuestion.type ==
                                        QuizQuestionType.fillBlank) ...[
                                      TextField(
                                        controller: _textController,
                                        enabled: !_hasAnswered,
                                        style: const TextStyle(
                                          color: AppStyles.navyDark,
                                        ),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Escribe la palabra o palabras...',
                                          hintStyle: const TextStyle(
                                            color: Color(0xFF52606D),
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFBBD4F2),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            borderSide: const BorderSide(
                                              color: AppStyles.royalBlue,
                                              width: 1.6,
                                            ),
                                          ),
                                        ),
                                        onSubmitted: _submitAnswer,
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppStyles.royalBlue,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        onPressed: _hasAnswered
                                            ? null
                                            : () => _submitAnswer(
                                                  _textController.text,
                                                ),
                                        child: const Text(
                                          'Comprobar respuesta',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (_hasAnswered) ...[
                                      const Divider(
                                        height: 24,
                                        color: Color(0xFFC7DDF7),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: (_isLastCorrect ?? false)
                                              ? const Color(0xFFE8F5E9)
                                              : const Color(0xFFFFEBEE),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: (_isLastCorrect ?? false)
                                                ? const Color(0xFF66BB6A)
                                                : const Color(0xFFEF5350),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              (_isLastCorrect ?? false)
                                                  ? '¡Correcto! +$_pointsPerCorrect pts'
                                                  : 'Incorrecto · Respuesta: ${currentQuestion.correctAnswer}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: (_isLastCorrect ?? false)
                                                    ? const Color(0xFF1B5E20)
                                                    : const Color(0xFFB71C1C),
                                              ),
                                            ),
                                            if (currentQuestion
                                                .explanation.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Text(
                                                currentQuestion.explanation,
                                                style: const TextStyle(
                                                  color: AppStyles.navyDark,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppStyles.navyDark,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 13,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        onPressed: _nextQuestion,
                                        icon: const Icon(Icons.arrow_forward),
                                        label: Text(
                                          _currentIndex + 1 >= questions.length
                                              ? 'Ver nota del partido'
                                              : 'Siguiente pregunta',
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../styles/app_styles.dart';

// Definimos los tres tipos de pregunta que pediste para el quiz.
enum QuizQuestionType { trueFalse, multipleChoice, fillBlank }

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
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // Null significa jugar con todas las preguntas mezcladas sin filtrar modo.
  QuizQuestionType? _selectedMode;

  final TextEditingController _textController = TextEditingController();

  int _currentIndex = 0;
  int _score = 0;
  int _answeredCount = 0;
  bool _hasAnswered = false;
  bool? _isLastCorrect;
  String? _selectedOption;

  // Banco inicial de preguntas de futbol en espanol.
  // Mas adelante podemos ampliar esta lista o generar preguntas extra.
  final List<QuizQuestion> _allQuestions = const [
    QuizQuestion(
      id: 'q1',
      type: QuizQuestionType.trueFalse,
      category: 'LaLiga',
      prompt: 'Un partido oficial de fútbol profesional dura 90 minutos reglamentarios divididos en dos partes de 45 minutos.',
      correctAnswer: 'Verdadero',
      explanation: 'Salvo prórroga o tanda de penaltis en eliminatorias, el tiempo reglamentario son dos partes de 45 minutos.',
    ),
    QuizQuestion(
      id: 'q2',
      type: QuizQuestionType.multipleChoice,
      category: 'Competiciones',
      prompt: '¿Qué competición europea enfrenta a los campeones de copa o clubes clasificados en un formato de eliminatorias directas?',
      options: [
        'A) Copa Mundial de Clubes',
        'B) UEFA Champions League',
        'C) Copa América',
        'D) Supercopa de España',
      ],
      correctAnswer: 'B) UEFA Champions League',
      explanation: 'La UEFA Champions League es la máxima competición de clubes en Europa.',
    ),
    QuizQuestion(
      id: 'q3',
      type: QuizQuestionType.fillBlank,
      category: 'Historia',
      prompt: 'Completa la palabra: La infracción cometida dentro del área propia que se sanciona con un lanzamiento desde los 11 metros se llama ______.',
      correctAnswer: 'penalti',
      acceptedAnswers: ['penalti', 'penalty', 'penal'],
      explanation: 'Se ejecuta desde el punto penal, situado a 11 metros de la portería.',
    ),
    QuizQuestion(
      id: 'q4',
      type: QuizQuestionType.trueFalse,
      category: 'Selecciones',
      prompt: 'En un saque de esquina (córner) es posible marcar gol directamente en la portería contraria.',
      correctAnswer: 'Verdadero',
      explanation: 'El gol olímpico es válido si el balón entra directo desde el saque de esquina sin tocar en otro jugador.',
    ),
    QuizQuestion(
      id: 'q5',
      type: QuizQuestionType.multipleChoice,
      category: 'Reglamento',
      prompt: '¿Cuántos jugadores de campo como máximo puede tener un equipo sobre el césped al inicio del partido (sin contar el portero)?',
      options: [
        'A) 9 jugadores',
        'B) 10 jugadores',
        'C) 11 jugadores',
        'D) 12 jugadores',
      ],
      correctAnswer: 'B) 10 jugadores',
      explanation: 'Son 11 futbolistas en total por equipo: 1 portero y 10 jugadores de campo.',
    ),
    QuizQuestion(
      id: 'q6',
      type: QuizQuestionType.fillBlank,
      category: 'Selecciones',
      prompt: 'Completa las palabras: El torneo de selecciones nacionales más importante del mundo se llama ______ ______.',
      correctAnswer: 'Copa Mundial',
      acceptedAnswers: [
        'copa mundial',
        'mundial',
        'copa del mundo',
        'fifa world cup',
      ],
      explanation: 'La Copa Mundial de la FIFA se disputa cada cuatro años entre selecciones nacionales.',
    ),
  ];

  List<QuizQuestion> get _activeQuestions {
    if (_selectedMode == null) {
      return _allQuestions;
    }
    return _allQuestions.where((q) => q.type == _selectedMode).toList();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  // Normalizamos texto (minusculas, sin tildes y sin espacios extra)
  // para que "Penalti", "penalti " o "pénalti" cuenten bien en completar palabra.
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
      _currentIndex = 0;
      _hasAnswered = false;
      _isLastCorrect = null;
      _selectedOption = null;
      _textController.clear();
    });
  }

  void _submitAnswer(String givenAnswer) {
    if (_hasAnswered || _activeQuestions.isEmpty) return;

    final question = _activeQuestions[_currentIndex];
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
      }
    });
  }

  void _nextQuestion() {
    final list = _activeQuestions;
    if (list.isEmpty) return;

    setState(() {
      if (_currentIndex + 1 < list.length) {
        _currentIndex += 1;
      } else {
        // Si llegamos al final del bloque, volvemos a empezar desde la primera.
        _currentIndex = 0;
      }
      _hasAnswered = false;
      _isLastCorrect = null;
      _selectedOption = null;
      _textController.clear();
    });
  }

  void _resetScore() {
    setState(() {
      _score = 0;
      _answeredCount = 0;
      _currentIndex = 0;
      _hasAnswered = false;
      _isLastCorrect = null;
      _selectedOption = null;
      _textController.clear();
    });
  }

  String _modeLabel(QuizQuestionType type) {
    switch (type) {
      case QuizQuestionType.trueFalse:
        return 'Verdadero / Falso';
      case QuizQuestionType.multipleChoice:
        return 'A, B, C, D';
      case QuizQuestionType.fillBlank:
        return 'Completar';
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = _activeQuestions;
    final currentQuestion = questions.isEmpty ? null : questions[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Hemeroteca'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reiniciar puntuación',
            onPressed: _resetScore,
          ),
        ],
      ),
      body: Column(
        children: [
          // Selector de modo de juego: todas o uno de los 3 tipos.
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Todos los modos'),
                    selected: _selectedMode == null,
                    onSelected: (_) => _changeMode(null),
                  ),
                ),
                for (final mode in QuizQuestionType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_modeLabel(mode)),
                      selected: _selectedMode == mode,
                      onSelected: (_) => _changeMode(mode),
                    ),
                  ),
              ],
            ),
          ),

          // Marcador superior con escala de azules de Hemeroteca FC.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppStyles.skyTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppStyles.borderBlue),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pregunta ${_currentIndex + 1} de ${questions.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppStyles.navyDark,
                    ),
                  ),
                  Text(
                    'Aciertos: $_score / $_answeredCount',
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
            child: currentQuestion == null
                ? const Center(
                    child: Text('No hay preguntas disponibles en este modo.'),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  style: AppStyles.subtitleStyle,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              currentQuestion.prompt,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppStyles.navyDark,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // 1) Modo Verdadero / Falso
                            if (currentQuestion.type ==
                                QuizQuestionType.trueFalse) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppStyles.royalBlue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      onPressed: _hasAnswered
                                          ? null
                                          : () {
                                              _selectedOption = 'Verdadero';
                                              _submitAnswer('Verdadero');
                                            },
                                      child: const Text('Verdadero'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppStyles.cobaltAccent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      onPressed: _hasAnswered
                                          ? null
                                          : () {
                                              _selectedOption = 'Falso';
                                              _submitAnswer('Falso');
                                            },
                                      child: const Text('Falso'),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // 2) Modo A, B, C, D
                            if (currentQuestion.type ==
                                QuizQuestionType.multipleChoice) ...[
                              for (final option in currentQuestion.options)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      alignment: Alignment.centerLeft,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 14,
                                      ),
                                      backgroundColor: _selectedOption == option
                                          ? AppStyles.skyTint
                                          : Colors.white,
                                      side: BorderSide(
                                        color: _selectedOption == option
                                            ? AppStyles.royalBlue
                                            : AppStyles.borderBlue,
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
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                            ],

                            // 3) Modo Completar palabra o palabras
                            if (currentQuestion.type ==
                                QuizQuestionType.fillBlank) ...[
                              TextField(
                                controller: _textController,
                                enabled: !_hasAnswered,
                                decoration: InputDecoration(
                                  hintText: 'Escribe la palabra o palabras...',
                                  filled: true,
                                  fillColor: AppStyles.iceSurface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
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
                                ),
                                onPressed: _hasAnswered
                                    ? null
                                    : () => _submitAnswer(_textController.text),
                                child: const Text('Comprobar respuesta'),
                              ),
                            ],

                            // Resultado y explicacion tras responder
                            if (_hasAnswered) ...[
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: (_isLastCorrect ?? false)
                                      ? const Color(0xFFE8F5E9)
                                      : const Color(0xFFFFEBEE),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (_isLastCorrect ?? false)
                                          ? '¡Correcto!'
                                          : 'Incorrecto · Respuesta: ${currentQuestion.correctAnswer}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: (_isLastCorrect ?? false)
                                            ? const Color(0xFF1B5E20)
                                            : const Color(0xFFB71C1C),
                                      ),
                                    ),
                                    if (currentQuestion
                                        .explanation
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        currentQuestion.explanation,
                                        style: AppStyles.subtitleStyle,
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
                                ),
                                onPressed: _nextQuestion,
                                icon: const Icon(Icons.arrow_forward),
                                label: const Text('Siguiente pregunta'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
// Gestiono la dinámica de preguntas, puntuación y avance de ronda de la sección de trivial futbolístico de forma aislada.

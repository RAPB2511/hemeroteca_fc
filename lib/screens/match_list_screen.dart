import 'package:flutter/material.dart';

import '../models/match.dart';
import '../services/football_api_service.dart';
import '../widgets/match_card.dart';
import 'match_detail_screen.dart';

class MatchListScreen extends StatefulWidget {
  const MatchListScreen({super.key, this.apiService});

  final FootballApiService? apiService;

  @override
  State<MatchListScreen> createState() => _MatchListScreenState();
}

class _MatchListScreenState extends State<MatchListScreen> {
  late final FootballApiService _apiService;
  late Future<List<Match>> _matchesFuture;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? FootballApiService();
    _matchesFuture = _apiService.fetchMatches(limit: 25);
  }

  Future<void> _refreshMatches() async {
    final nextFuture = _apiService.fetchMatches(limit: 25);
    setState(() {
      _matchesFuture = nextFuture;
    });
    await nextFuture;
  }

  void _openDetail(Match match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MatchDetailScreen(match: match, apiService: _apiService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hemeroteca FC'),
        actions: [
          IconButton(
            onPressed: _refreshMatches,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: FutureBuilder<List<Match>>(
        future: _matchesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No se pudieron cargar los partidos:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refreshMatches,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final matches = snapshot.data ?? const <Match>[];
          if (matches.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshMatches,
              child: ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Text('No hay partidos disponibles ahora mismo.'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshMatches,
            child: ListView.builder(
              itemCount: matches.length + 1,
              itemBuilder: (context, index) {
                if (index == matches.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Powered by SportScore',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  );
                }

                final match = matches[index];
                return MatchCard(match: match, onTap: () => _openDetail(match));
              },
            ),
          );
        },
      ),
    );
  }
}
// Estructuro la navegación principal con barra inferior para cambiar entre la vista de partidos/exploración, favoritos y la sección de quiz.
// Separo el listado de partidos y el detalle del encuentro para mantener cada pantalla enfocada y por debajo del límite de líneas de modularización.

import 'package:flutter/material.dart';

import '../models/competition_group.dart';
import '../services/football_api_service.dart';
import 'league_matches_screen.dart';

class CompetitionsScreen extends StatelessWidget {
  const CompetitionsScreen({
    super.key,
    required this.country,
    this.apiService,
    this.selectedDate,
  });

  final CountryGroup country;
  final FootballApiService? apiService;
  final String? selectedDate;

  Widget _buildLeagueLogo(String? logoUrl) {
    final trimmed = (logoUrl ?? '').trim();
    if (trimmed.isEmpty) {
      return const CircleAvatar(
        radius: 20,
        child: Icon(Icons.emoji_events, size: 22),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.network(
        trimmed,
        width: 40,
        height: 40,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const CircleAvatar(
          radius: 20,
          child: Icon(Icons.emoji_events, size: 22),
        ),
      ),
    );
  }

  void _openCompetition(BuildContext context, CompetitionInfo competition) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LeagueMatchesScreen(
          competition: competition,
          apiService: apiService,
          selectedDate: selectedDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final competitions = country.competitions;

    return Scaffold(
      backgroundColor: const Color(0xFFEAF3FF),
      appBar: AppBar(title: Text(country.name)),
      body: competitions.isEmpty
          ? const Center(
              child: Text('No hay competiciones disponibles para este país.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: competitions.length,
              itemBuilder: (context, index) {
                final comp = competitions[index];
                return Card(
                  color: const Color(0xFFF4F9FF),
                  child: ListTile(
                    leading: _buildLeagueLogo(comp.logo),
                    title: Text(comp.name),
                    subtitle: Text('${comp.matches.length} partidos'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openCompetition(context, comp),
                  ),
                );
              },
            ),
    );
  }
}
// Propago competitionLogo desde la competición hacia LeagueMatchesCard para mantener coherencia visual en todas las pantallas donde se listan partidos.
// Mantengo CompetitionsScreen y LeagueMatchesScreen separadas para conservar la navegación por país y competición de forma modular.
// Muestro las competiciones disponibles de un país con su logo y número de partidos para entrar directo a cada torneo.

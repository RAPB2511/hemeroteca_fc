import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/match_detail.dart';
import '../services/football_api_service.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({super.key, required this.match, this.apiService});

  final Match match;
  final FootballApiService? apiService;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late final FootballApiService _apiService;
  late Future<MatchDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? FootballApiService();
    _detailFuture = _loadDetail();
  }

  String? _extractSlug(String url) {
    final segments = url
        .split('/')
        .where((segment) => segment.trim().isNotEmpty)
        .toList();
    final matchIndex = segments.indexOf('match');
    if (matchIndex != -1 && matchIndex + 1 < segments.length) {
      return segments[matchIndex + 1];
    }
    return null;
  }

  Future<MatchDetail> _loadDetail() async {
    final slug = _extractSlug(widget.match.matchUrl);
    if (slug == null || slug.isEmpty) {
      return MatchDetail.fromJson(
        const <String, dynamic>{},
        fallbackMatch: widget.match,
      );
    }

    try {
      final raw = await _apiService.fetchMatchDetailRaw(slug: slug);
      return MatchDetail.fromJson(raw, fallbackMatch: widget.match);
    } catch (_) {
      return MatchDetail.fromJson(
        const <String, dynamic>{},
        fallbackMatch: widget.match,
      );
    }
  }

  String _formatIncident(MatchIncident item) {
    final min = item.minute != null ? "${item.minute}' " : '';
    final sideLabel = item.side == 'home'
        ? '(Local)'
        : item.side == 'away'
        ? '(Visitante)'
        : '';

    if (item.type.toLowerCase().contains('sub')) {
      final inName = item.playerIn ?? '';
      final outName = item.playerOut ?? '';
      return '$min${item.type} $sideLabel: ⬆ $inName / ⬇ $outName'.trim();
    }

    final playerName = item.player ?? '';
    return '$min${item.type} $sideLabel: $playerName'.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.match.homeTeam} vs ${widget.match.awayTeam}'),
      ),
      body: FutureBuilder<MatchDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final detail =
              snapshot.data ??
              MatchDetail.fromJson(
                const <String, dynamic>{},
                fallbackMatch: widget.match,
              );

          final scoreText =
              (detail.homeScore != null && detail.awayScore != null)
              ? '${detail.homeScore} - ${detail.awayScore}'
              : 'vs';

          final htText =
              (detail.homeHtScore != null && detail.awayHtScore != null)
              ? 'Descanso: ${detail.homeHtScore} - ${detail.awayHtScore}'
              : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (detail.competition != null || detail.round != null)
                Text(
                  [
                    if (detail.competition != null) detail.competition!,
                    if (detail.round != null) detail.round!,
                    if (detail.country != null) detail.country!,
                  ].join(' · '),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: Text(
                      detail.homeTeam,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      scoreText,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      detail.awayTeam,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              if (htText != null || detail.statusText != null) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    if (detail.statusText != null) detail.statusText!,
                    ?htText,
                  ].join(' · '),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (detail.referee != null && detail.referee!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Árbitro: ${detail.referee}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const Divider(height: 28),
              Text(
                'Incidencias (${detail.incidents.length})',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (detail.incidents.isEmpty)
                const Text('Sin incidencias registradas.')
              else
                ...detail.incidents.map(
                  (inc) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(_formatIncident(inc)),
                  ),
                ),
              const Divider(height: 28),
              Text(
                'Alineaciones iniciales',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (detail.homeFormation != null || detail.awayFormation != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Formaciones: ${detail.homeFormation ?? '-'} vs ${detail.awayFormation ?? '-'}',
                  ),
                ),
              if (detail.homeXi.isNotEmpty) ...[
                Text(
                  '${detail.homeTeam} (XI):',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ...detail.homeXi.map(
                  (p) => Text(
                    '${p.number != null ? '#${p.number} ' : ''}${p.name}${p.captain ? ' (C)' : ''}',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (detail.awayXi.isNotEmpty) ...[
                Text(
                  '${detail.awayTeam} (XI):',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ...detail.awayXi.map(
                  (p) => Text(
                    '${p.number != null ? '#${p.number} ' : ''}${p.name}${p.captain ? ' (C)' : ''}',
                  ),
                ),
              ],
              const Divider(height: 28),
              const Text(
                'Powered by SportScore',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}

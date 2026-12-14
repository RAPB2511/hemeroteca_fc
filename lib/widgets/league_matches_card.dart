import 'package:flutter/material.dart';

import '../models/match.dart';
import '../screens/match_detail_screen.dart';
import '../styles/app_styles.dart';

class LeagueMatchesCard extends StatelessWidget {
  const LeagueMatchesCard({
    super.key,
    required this.competitionName,
    required this.countryName,
    required this.matches,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.isLiveChecker,
    this.competitionLogo,
  });

  final String competitionName;
  final String countryName;
  final String? competitionLogo;
  final List<Match> matches;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final bool Function(Match match) isLiveChecker;

  bool _isFinished(Match m) {
    final s = '${m.status ?? ''} ${m.statusText ?? ''}'.toLowerCase().trim();
    return s.contains('finished') ||
        s.contains('ft') ||
        s.contains('final') ||
        s.contains('ended') ||
        s.contains('full-time') ||
        s.contains('full time');
  }

  DateTime _lastSundayOfMonth(int year, int month) {
    final lastDay = DateTime.utc(year, month + 1, 0);
    final offsetFromSunday = lastDay.weekday % 7;
    return DateTime.utc(year, month, lastDay.day - offsetFromSunday, 1);
  }

  int _spainOffsetHours(DateTime utcDate) {
    final utc = utcDate.isUtc ? utcDate : utcDate.toUtc();
    final dstStart = _lastSundayOfMonth(utc.year, 3);
    final dstEnd = _lastSundayOfMonth(utc.year, 10);
    final isDst = !utc.isBefore(dstStart) && utc.isBefore(dstEnd);
    return isDst ? 2 : 1;
  }

  String _formatSpainHm(DateTime utcDate) {
    final utc = utcDate.isUtc ? utcDate : utcDate.toUtc();
    final spainTime = utc.add(Duration(hours: _spainOffsetHours(utc)));
    final hh = spainTime.hour.toString().padLeft(2, '0');
    final mm = spainTime.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String? _formatKickoffTime(String? rawTime) {
    final value = (rawTime ?? '').trim();
    if (value.isEmpty) return null;

    final parsedDate = DateTime.tryParse(value);
    if (parsedDate != null) {
      final hasTimezone = value.endsWith('Z') ||
          value.endsWith('z') ||
          RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(value);
      final utcDate = hasTimezone
          ? parsedDate.toUtc()
          : DateTime.utc(
              parsedDate.year,
              parsedDate.month,
              parsedDate.day,
              parsedDate.hour,
              parsedDate.minute,
              parsedDate.second,
            );
      return _formatSpainHm(utcDate);
    }

    final hmMatch = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(value);
    if (hmMatch != null) {
      final hh = int.tryParse(hmMatch.group(1)!);
      final mm = int.tryParse(hmMatch.group(2)!);
      if (hh != null &&
          mm != null &&
          hh >= 0 &&
          hh < 24 &&
          mm >= 0 &&
          mm < 60) {
        final now = DateTime.now().toUtc();
        final utcKickoff = DateTime.utc(now.year, now.month, now.day, hh, mm);
        return _formatSpainHm(utcKickoff);
      }
    }

    return null;
  }

  String _leftStatusLabel(Match m, bool isLive) {
    if (isLive) {
      final rawMin = (m.liveMinute ?? '').trim();
      if (rawMin.isNotEmpty) {
        return rawMin.endsWith("'") ? rawMin : "$rawMin'";
      }
      return 'VIVO';
    }
    if (_isFinished(m)) return 'FT';

    final formattedTime = _formatKickoffTime(m.time);
    if (formattedTime != null) return formattedTime;

    final raw = (m.statusText ?? m.status ?? '').trim();
    if (raw.toLowerCase() == 'not started' || raw.toLowerCase() == 'ns') {
      return '-';
    }
    return raw.isNotEmpty ? raw : '-';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFF0F7FF),
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppStyles.royalBlue, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            color: AppStyles.royalBlue,
            child: Row(
              children: [
                _buildLeagueLogo(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        competitionName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        countryName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD6E9FF),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color:
                        isFavorite ? Colors.redAccent.shade100 : Colors.white,
                  ),
                  tooltip: isFavorite
                      ? 'Quitar liga de favoritos'
                      : 'Añadir liga a favoritos',
                  onPressed: onToggleFavorite,
                ),
              ],
            ),
          ),
          for (final m in matches) _buildSofascoreMatchRow(context, m),
        ],
      ),
    );
  }

  Widget _buildLeagueLogo() {
    final logoUrl = (competitionLogo ?? '').trim();
    if (logoUrl.isEmpty) {
      return const CircleAvatar(
        radius: 14,
        backgroundColor: Colors.white24,
        child: Icon(Icons.emoji_events, size: 16, color: Colors.white),
      );
    }
    return CircleAvatar(
      radius: 14,
      backgroundColor: Colors.white,
      child: ClipOval(
        child: Image.network(
          logoUrl,
          width: 22,
          height: 22,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.emoji_events,
            size: 16,
            color: AppStyles.royalBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildTeamBadge(String? logoUrl) {
    final url = (logoUrl ?? '').trim();
    if (url.isEmpty) {
      return Icon(Icons.shield_outlined, size: 17, color: Colors.grey.shade500);
    }
    return SizedBox(
      width: 18,
      height: 18,
      child: Image.network(
        url,
        width: 18,
        height: 18,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.shield_outlined, size: 17, color: Colors.grey.shade500),
      ),
    );
  }

  Widget _buildSofascoreMatchRow(BuildContext context, Match m) {
    final isLive = isLiveChecker(m);
    final hasScore = m.homeScore != null && m.awayScore != null;
    final homeWon = hasScore && m.homeScore! > m.awayScore!;
    final awayWon = hasScore && m.awayScore! > m.homeScore!;
    final isDraw = hasScore && m.homeScore! == m.awayScore!;

    TextStyle teamStyle({required bool won}) {
      if (!hasScore) {
        return const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppStyles.navyDark,
        );
      }
      if (!isDraw && won) {
        return const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.bold,
          color: AppStyles.navyDark,
        );
      }
      return TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.normal,
        color: Colors.grey.shade600,
      );
    }

    TextStyle scoreStyle({required bool won}) {
      if (isLive) {
        return TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.red.shade700,
        );
      }
      if (!isDraw && won) {
        return const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppStyles.navyDark,
        );
      }
      return TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: Colors.grey.shade600,
      );
    }

    return Column(
      children: [
        const Divider(height: 1, color: Color(0xFFD4E7FF)),
        InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => MatchDetailScreen(match: m),
            ),
          ),
          child: Container(
            color: const Color(0xFFF4F9FF),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Text(
                    _leftStatusLabel(m, isLive),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isLive ? FontWeight.bold : FontWeight.w500,
                      color:
                          isLive ? Colors.red.shade700 : Colors.grey.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildTeamBadge(m.homeLogo),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              m.homeTeam,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: teamStyle(won: homeWon),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildTeamBadge(m.awayLogo),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              m.awayTeam,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: teamStyle(won: awayWon),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (hasScore)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${m.homeScore}', style: scoreStyle(won: homeWon)),
                      const SizedBox(height: 4),
                      Text('${m.awayScore}', style: scoreStyle(won: awayWon)),
                    ],
                  ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppStyles.royalBlue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
// Recibo competitionLogo de forma opcional para mostrar el logo de la competición en la cabecera cuando esté disponible, con fallback al icono de trofeo si no hay URL o falla la red.
// Refuerzo la identidad visual de Hemeroteca FC con cabecera en azul fuerte y filas en azul claro para distinguir cada competición y sus partidos.
// Aplico estilos, ganador en negrita y tono oscuro, perdedor en gris apagado sin negrita, ambos en gris apagado sin negrita en empate, y marcador en rojo cuando está en vivo.
// Convierto la hora UTC de la API a la hora oficial de España peninsular (UTC+1 / UTC+2) para que la hora del partido no dependa del offset del emulador.
// Muestro los escudos de ambos equipos junto a su nombre con icono de respaldo si falta la imagen o falla su descarga.

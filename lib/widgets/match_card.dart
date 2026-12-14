import 'package:flutter/material.dart';

import '../models/match.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.match, this.onTap});

  final Match match;
  final VoidCallback? onTap;

  Widget _buildLogo(String? url, IconData fallbackIcon) {
    if (url == null || url.trim().isEmpty) {
      return Icon(fallbackIcon, size: 28);
    }
    return Image.network(
      url,
      width: 28,
      height: 28,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(fallbackIcon, size: 28),
    );
  }

  String _formatScore() {
    if (match.homeScore != null && match.awayScore != null) {
      return '${match.homeScore} - ${match.awayScore}';
    }
    return 'vs';
  }

  String _formatStatus() {
    if (match.liveMinute != null && match.liveMinute!.trim().isNotEmpty) {
      return "${match.liveMinute}'";
    }
    if (match.statusText != null && match.statusText!.trim().isNotEmpty) {
      return match.statusText!;
    }
    return match.status ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final competitionLabel = [
      if (match.competition != null && match.competition!.isNotEmpty)
        match.competition!,
      if (match.country != null && match.country!.isNotEmpty) match.country!,
    ].join(' · ');

    final statusLabel = _formatStatus();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      competitionLabel.isNotEmpty
                          ? competitionLabel
                          : 'Football',
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (statusLabel.isNotEmpty)
                    Text(
                      statusLabel,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        _buildLogo(match.homeLogo, Icons.shield),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            match.homeTeam,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      _formatScore(),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            match.awayTeam,
                            textAlign: TextAlign.end,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildLogo(match.awayLogo, Icons.shield_outlined),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

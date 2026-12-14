import 'package:flutter/material.dart';
import 'package:football_lineup/football_lineup.dart';
import 'package:timeline_tile/timeline_tile.dart';

import '../models/match.dart';
import '../models/match_detail.dart';
import '../services/favorites_services.dart';
import '../services/football_api_service.dart';
import '../services/match_push_service.dart';
import '../styles/app_styles.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({super.key, required this.match, this.apiService});

  final Match match;
  final FootballApiService? apiService;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late final FootballApiService _apiService;
  late Future<_MatchDetailBundle> _detailFuture;
  int _selectedLineupSide = 0; // 0 = Local, 1 = Visitante

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? FootballApiService();
    _detailFuture = _loadDetail();
    FavoritesService.instance.addListener(_onFavoritesChanged);
    FavoritesService.instance.loadFavorites();
  }

  @override
  void dispose() {
    FavoritesService.instance.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  String _resolveTeamId(String? explicitId, String teamName) {
    final cleanId = (explicitId ?? '').trim();
    if (cleanId.isNotEmpty && cleanId != 'null') {
      return cleanId;
    }
    final normalized = teamName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return normalized.isNotEmpty ? 'team_$normalized' : 'team_unknown';
  }

  FavoriteItem _buildTeamFavoriteItem({
    required String? explicitId,
    required String teamName,
    required MatchDetail detail,
    String? logoUrl,
  }) {
    final cleanName = teamName.trim().isNotEmpty ? teamName.trim() : 'Equipo';
    final subtitleParts = <String>[
      if (detail.country != null && detail.country!.trim().isNotEmpty)
        detail.country!.trim(),
      if (detail.competition != null && detail.competition!.trim().isNotEmpty)
        detail.competition!.trim(),
    ];

    final cleanLogo = (logoUrl ?? '').trim();

    return FavoriteItem(
      id: _resolveTeamId(explicitId, cleanName),
      type: FavoriteType.team,
      title: cleanName,
      subtitle: subtitleParts.isNotEmpty ? subtitleParts.join(' · ') : null,
      logoUrl: cleanLogo.isNotEmpty ? cleanLogo : null,
    );
  }

  Future<void> _onToggleTeamFavorite(FavoriteItem item) async {
    final favService = FavoritesService.instance;
    final willBeFavorite = !favService.isFavorite(item.type, item.id);
    await favService.toggleFavorite(item);
    await MatchPushService.instance.setFavoriteSubscription(
      item: item,
      subscribe: willBeFavorite,
    );
  }

  Widget _buildTeamFavoriteButton({
    required String? explicitId,
    required String teamName,
    required MatchDetail detail,
    String? logoUrl,
  }) {
    final item = _buildTeamFavoriteItem(
      explicitId: explicitId,
      teamName: teamName,
      detail: detail,
      logoUrl: logoUrl,
    );
    final isFav = FavoritesService.instance.isFavorite(item.type, item.id);

    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      tooltip: isFav ? 'Quitar de favoritos' : 'Añadir a favoritos',
      icon: Icon(
        isFav ? Icons.favorite : Icons.favorite_border,
        size: 20,
        color: isFav ? AppStyles.royalBlue : AppStyles.navyDark,
      ),
      onPressed: () => _onToggleTeamFavorite(item),
    );
  }

  static const Map<String, String> _accentedTokens = <String, String>{
    // Ciudades y lugares frecuentes
    'coruna': 'Coruña',
    'a coruna': 'La Coruña',
    'la coruna': 'La Coruña',
    'cordoba': 'Córdoba',
    'almeria': 'Almería',
    'cadiz': 'Cádiz',
    'leon': 'León',
    'malaga': 'Málaga',
    'merida': 'Mérida',
    'castellon': 'Castellón',
    'san sebastian': 'San Sebastián',
    'gijon': 'Gijón',
    'avila': 'Ávila',
    'caceres': 'Cáceres',
    'jaen': 'Jaén',
    'logrono': 'Logroño',
    'siguenza': 'Sigüenza',

    // Apellidos y nombres frecuentes sin tilde/virgulilla
    'martin': 'Martín',
    'garcia': 'García',
    'lopez': 'López',
    'perez': 'Pérez',
    'gomez': 'Gómez',
    'sanchez': 'Sánchez',
    'alvarez': 'Álvarez',
    'fernandez': 'Fernández',
    'rodriguez': 'Rodríguez',
    'jimenez': 'Jiménez',
    'ramirez': 'Ramírez',
    'munoz': 'Muñoz',
    'ibanez': 'Ibáñez',
    'nunez': 'Núñez',
    'dominguez': 'Domínguez',
    'vazquez': 'Vázquez',
    'gutierrez': 'Gutiérrez',
    'marquez': 'Márquez',
    'chavez': 'Chávez',
    'benitez': 'Benítez',
    'suarez': 'Suárez',
    'valdez': 'Valdéz',
    'ortiz': 'Ortíz',
    'roman': 'Román',
    'tomas': 'Tomás',
    'andres': 'Andrés',
    'jesus': 'Jesús',
    'angel': 'Ángel',
    'raúl': 'Raúl',
    'raul': 'Raúl',
    'hector': 'Héctor',
    'oscar': 'Óscar',
    'inigo': 'Íñigo',
    'ruben': 'Rubén',
    'sergio': 'Sergio',
    'adrian': 'Adrián',
    'ivan': 'Iván',
    'dario': 'Darío',
    'mikel': 'Mikel',
    'jonathan': 'Jonathan',
  };

  String _applyCase(String source, String target) {
    if (target.isEmpty) return source;
    if (source == source.toUpperCase() && source.length > 1) {
      return target.toUpperCase();
    }
    final first = source[0];
    if (first == first.toUpperCase()) {
      return target[0].toUpperCase() + target.substring(1);
    }
    return target[0].toLowerCase() + target.substring(1);
  }

  String _restoreAccents(String text) {
    if (text.isEmpty) return text;

    var result = text.replaceAllMapped(
      RegExp(r"\b(?:a coruna|la coruna|san sebastian)\b", caseSensitive: false),
      (match) {
        final token = match.group(0)!;
        final mapped = _accentedTokens[token.toLowerCase()];
        return mapped != null ? _applyCase(token, mapped) : token;
      },
    );

    result = result.replaceAllMapped(RegExp(r"[A-Za-zÀ-ÿ']+"), (match) {
      final token = match.group(0)!;
      final mapped = _accentedTokens[token.toLowerCase()];
      return mapped != null ? _applyCase(token, mapped) : token;
    });

    return result;
  }

  String? _extractSlug(String url) {
    final segments =
        url.split('/').where((segment) => segment.trim().isNotEmpty).toList();
    final matchIndex = segments.indexOf('match');
    if (matchIndex != -1 && matchIndex + 1 < segments.length) {
      return segments[matchIndex + 1];
    }
    return null;
  }

  String? _cleanNullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : _restoreAccents(text);
  }

  String? _formatMatchTime(dynamic rawTime) {
    final text = _cleanNullableString(rawTime);
    if (text == null) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;

    final adjusted = parsed.toUtc().add(const Duration(hours: 1));
    final hh = adjusted.hour.toString().padLeft(2, '0');
    final mm = adjusted.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  _MatchExtraInfo _parseMatchExtra(Map<String, dynamic> raw) {
    final matchNode = raw['match'] is Map<String, dynamic>
        ? raw['match'] as Map<String, dynamic>
        : raw;

    return _MatchExtraInfo(
      venue: _cleanNullableString(matchNode['venue']),
      venueCity: _cleanNullableString(matchNode['venue_city']),
      referee: _cleanNullableString(matchNode['referee']),
      timeFormatted: _formatMatchTime(matchNode['time']),
    );
  }

  List<_EnrichedPlayer> _parsePlayersFromRaw(
    Map<String, dynamic> raw,
    String listKey,
  ) {
    final matchNode = raw['match'] is Map<String, dynamic>
        ? raw['match'] as Map<String, dynamic>
        : raw;
    final lineupsNode = matchNode['lineups'] is Map<String, dynamic>
        ? matchNode['lineups'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final rawList = lineupsNode[listKey];
    if (rawList is! List) return const <_EnrichedPlayer>[];

    final result = <_EnrichedPlayer>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;
      final base = MatchPlayer.fromJson(item);
      final rawRating = _cleanNullableString(item['rating']);
      final validRating =
          (rawRating != null && rawRating != '0.0' && rawRating != '0')
              ? rawRating
              : null;
      final isCaptain = item['captain'] == true;

      result.add(
        _EnrichedPlayer(
          player: base,
          rating: validRating,
          isCaptain: isCaptain,
        ),
      );
    }
    return result;
  }

  Future<_MatchDetailBundle> _loadDetail() async {
    final fallbackDetail = MatchDetail.fromJson(
      const <String, dynamic>{},
      fallbackMatch: widget.match,
    );

    final slug = _extractSlug(widget.match.matchUrl);
    if (slug == null || slug.isEmpty) {
      return _MatchDetailBundle(
        detail: fallbackDetail,
        extra: const _MatchExtraInfo(),
        homeSubsMeta: const <_EnrichedPlayer>[],
        awaySubsMeta: const <_EnrichedPlayer>[],
      );
    }

    try {
      final dynamic raw = await _apiService.fetchMatchDetailRaw(slug: slug);
      final Map<String, dynamic> rawMap =
          raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
      final MatchDetail parsedDetail = MatchDetail.fromJson(
        rawMap,
        fallbackMatch: widget.match,
      );

      return _MatchDetailBundle(
        detail: parsedDetail,
        extra: _parseMatchExtra(rawMap),
        homeSubsMeta: _parsePlayersFromRaw(rawMap, 'home_subs'),
        awaySubsMeta: _parsePlayersFromRaw(rawMap, 'away_subs'),
      );
    } catch (_) {
      return _MatchDetailBundle(
        detail: fallbackDetail,
        extra: const _MatchExtraInfo(),
        homeSubsMeta: const <_EnrichedPlayer>[],
        awaySubsMeta: const <_EnrichedPlayer>[],
      );
    }
  }

  Widget _buildTeamShield(String? logoUrl, {double size = 44}) {
    final url = (logoUrl ?? '').trim();
    if (url.isEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: AppStyles.skyTint,
        child: Icon(
          Icons.shield_outlined,
          size: size * 0.55,
          color: AppStyles.royalBlue,
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => CircleAvatar(
          radius: size / 2,
          backgroundColor: AppStyles.skyTint,
          child: Icon(
            Icons.shield_outlined,
            size: size * 0.55,
            color: AppStyles.royalBlue,
          ),
        ),
      ),
    );
  }

  _IncidentVisual _incidentVisual(MatchIncident inc) {
    final t = inc.type.toLowerCase();
    if (t.contains('own')) {
      return const _IncidentVisual(
        label: 'Gol en propia',
        icon: Icons.sports_soccer,
        color: Colors.redAccent,
        bgColor: AppStyles.skyTint,
      );
    }
    if (t.contains('pen')) {
      return const _IncidentVisual(
        label: 'Penalti',
        icon: Icons.sports_soccer,
        color: AppStyles.royalBlue,
        bgColor: AppStyles.skyTint,
      );
    }
    if (inc.isGoal || t.contains('goal') || t.contains('gol')) {
      return const _IncidentVisual(
        label: 'Gol',
        icon: Icons.sports_soccer,
        color: AppStyles.navyDark,
        bgColor: AppStyles.skyTint,
      );
    }
    if (t.contains('red')) {
      return const _IncidentVisual(
        label: 'Tarjeta roja',
        icon: Icons.style,
        color: Colors.red,
        bgColor: AppStyles.iceSurface,
      );
    }
    if (t.contains('yellow')) {
      return const _IncidentVisual(
        label: 'Tarjeta amarilla',
        icon: Icons.style,
        color: Colors.amber,
        bgColor: AppStyles.iceSurface,
      );
    }
    if (t.contains('sub')) {
      return const _IncidentVisual(
        label: 'Cambio',
        icon: Icons.swap_horiz,
        color: AppStyles.cobaltAccent,
        bgColor: AppStyles.skyTint,
      );
    }
    if (t.contains('foul') || t.contains('falta')) {
      return const _IncidentVisual(
        label: 'Falta',
        icon: Icons.sports,
        color: AppStyles.primaryLight,
        bgColor: AppStyles.skyTint,
      );
    }
    return _IncidentVisual(
      label: inc.type,
      icon: Icons.info_outline,
      color: AppStyles.royalBlue,
      bgColor: AppStyles.skyTint,
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppStyles.borderBlue),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppStyles.royalBlue),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppStyles.navyDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(MatchDetail detail, _MatchExtraInfo extra) {
    final scoreText = (detail.homeScore != null && detail.awayScore != null)
        ? '${detail.homeScore} - ${detail.awayScore}'
        : 'vs';

    final venueLabel = (extra.venue != null && extra.venueCity != null)
        ? '${extra.venue} (${extra.venueCity})'
        : (extra.venue ?? extra.venueCity);

    final chips = <Widget>[
      if (extra.timeFormatted != null)
        _buildMetaChip(Icons.schedule_rounded, extra.timeFormatted!),
      if (venueLabel != null)
        _buildMetaChip(Icons.stadium_outlined, venueLabel),
      if (extra.referee != null)
        _buildMetaChip(Icons.sports_outlined, extra.referee!),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppStyles.skyTint,
        border: Border(bottom: BorderSide(color: AppStyles.borderBlue)),
      ),
      child: Column(
        children: [
          if (detail.competition != null ||
              detail.round != null ||
              detail.country != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                [
                  if (detail.competition != null) detail.competition!,
                  if (detail.round != null) detail.round!,
                  if (detail.country != null) detail.country!,
                ].join(' · '),
                textAlign: TextAlign.center,
                style: AppStyles.subtitleStyle,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildTeamShield(widget.match.homeLogo),
                    const SizedBox(height: 6),
                    Text(
                      detail.homeTeam,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.cardTitleStyle,
                    ),
                    const SizedBox(height: 2),
                    _buildTeamFavoriteButton(
                      explicitId: detail.homeTeamId,
                      teamName: detail.homeTeam,
                      detail: detail,
                      logoUrl: detail.homeLogo ?? widget.match.homeLogo,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  scoreText,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppStyles.navyDark,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _buildTeamShield(widget.match.awayLogo),
                    const SizedBox(height: 6),
                    Text(
                      detail.awayTeam,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.cardTitleStyle,
                    ),
                    const SizedBox(height: 2),
                    _buildTeamFavoriteButton(
                      explicitId: detail.awayTeamId,
                      teamName: detail.awayTeam,
                      detail: detail,
                      logoUrl: detail.awayLogo ?? widget.match.awayLogo,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: chips,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIncidentCardContent(
    MatchIncident inc,
    _IncidentVisual visual, {
    required bool alignRight,
  }) {
    final isSub = inc.type.toLowerCase().contains('sub');
    final minuteLabel = inc.minute != null ? "${inc.minute}'" : '';

    final mainText = isSub
        ? '${inc.playerIn ?? '-'}  /  ${inc.playerOut ?? '-'}'
        : (inc.player ?? '-');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppStyles.borderBlue),
      ),
      child: Row(
        textDirection: alignRight ? TextDirection.rtl : TextDirection.ltr,
        children: [
          if (minuteLabel.isNotEmpty) ...[
            Text(
              minuteLabel,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: AppStyles.royalBlue,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: alignRight
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  visual.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: visual.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  mainText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: alignRight ? TextAlign.right : TextAlign.left,
                  style: AppStyles.cardTitleStyle.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isMatchFinished(MatchDetail detail) {
    final status =
        (detail.statusText ?? detail.status ?? '').trim().toLowerCase();
    if (status.contains('ft') ||
        status.contains('full') ||
        status.contains('final') ||
        status.contains('ended') ||
        status.contains('finished')) {
      return true;
    }
    return detail.homeScore != null && detail.awayScore != null;
  }

  Widget _buildFullTimeBanner(MatchDetail detail) {
    final scorePart = (detail.homeScore != null && detail.awayScore != null)
        ? ' (${detail.homeScore} - ${detail.awayScore})'
        : '';

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppStyles.skyTint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppStyles.borderBlue),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.flag_rounded, size: 18, color: AppStyles.navyDark),
            const SizedBox(width: 8),
            Text(
              'Fin del partido$scorePart',
              style: AppStyles.cardTitleStyle.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineTab(MatchDetail detail) {
    if (detail.incidents.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Sin incidencias registradas para este partido.',
            style: AppStyles.subtitleStyle,
          ),
        ),
      );
    }

    final showFullTime = _isMatchFinished(detail);
    final totalItems = detail.incidents.length + (showFullTime ? 1 : 0);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
      itemCount: totalItems,
      itemBuilder: (context, index) {
        if (showFullTime && index == detail.incidents.length) {
          return _buildFullTimeBanner(detail);
        }

        final inc = detail.incidents[index];
        final visual = _incidentVisual(inc);
        final isAway = inc.side == 'away';

        final leftWidget = isAway
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: _buildIncidentCardContent(
                  inc,
                  visual,
                  alignRight: false,
                ),
              );

        final rightWidget = isAway
            ? Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 8),
                child: _buildIncidentCardContent(inc, visual, alignRight: true),
              )
            : const SizedBox.shrink();

        return TimelineTile(
          alignment: TimelineAlign.center,
          isFirst: index == 0,
          isLast: index == totalItems - 1,
          beforeLineStyle: const LineStyle(
            color: AppStyles.borderBlue,
            thickness: 2,
          ),
          afterLineStyle: const LineStyle(
            color: AppStyles.borderBlue,
            thickness: 2,
          ),
          indicatorStyle: IndicatorStyle(
            width: 30,
            height: 30,
            indicator: Container(
              decoration: BoxDecoration(
                color: visual.bgColor,
                shape: BoxShape.circle,
                border: Border.all(color: visual.color, width: 1.5),
              ),
              child: Icon(visual.icon, size: 16, color: visual.color),
            ),
          ),
          startChild: leftWidget,
          endChild: rightWidget,
        );
      },
    );
  }

  static const Set<String> _nameParticles = <String>{
    'de',
    'del',
    'della',
    'di',
    'da',
    'do',
    'dos',
    'das',
    'la',
    'las',
    'los',
    'van',
    'von',
    'san',
    'santa',
  };

  String _formatPitchPlayerName(String rawName) {
    final cleaned = _restoreAccents(rawName.trim());
    if (cleaned.isEmpty) return 'Jugador';

    final parts =
        cleaned.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.length == 1) return parts.first;

    final firstInitial = parts.first[0].toUpperCase();

    var idx = 1;
    while (idx < parts.length - 1 &&
        _nameParticles.contains(parts[idx].toLowerCase())) {
      idx++;
    }

    final firstSurname = _restoreAccents(parts[idx]);
    return '$firstInitial.$firstSurname';
  }

  int _lineBucket(MatchPlayer p) {
    final pos = (p.position ?? '').trim().toUpperCase();
    if (pos == 'G' || pos.startsWith('GK') || pos.contains('KEEPER')) return 0;
    if (pos == 'D' || pos.contains('DEF') || pos.contains('BACK')) return 1;
    if (pos == 'F' || pos.contains('FWD') || pos.contains('FOR')) return 3;
    return 2;
  }

  List<String> _codesForLine(int count, int bucket) {
    if (count <= 0) return const <String>[];
    if (bucket == 0) return List<String>.filled(count, 'GK');

    if (bucket == 1) {
      if (count == 3) return const <String>['CB', 'CB', 'CB'];
      if (count == 4) return const <String>['LB', 'CB', 'CB', 'RB'];
      if (count == 5) return const <String>['LWB', 'CB', 'CB', 'CB', 'RWB'];
      return List<String>.filled(count, 'CB');
    }

    if (bucket == 2) {
      if (count == 3) return const <String>['CDM', 'CM', 'CAM'];
      if (count == 4) return const <String>['LM', 'CDM', 'CAM', 'RM'];
      if (count == 5) return const <String>['LM', 'CDM', 'CM', 'CAM', 'RM'];
      return List<String>.filled(count, 'CM');
    }

    if (count == 1) return const <String>['ST'];
    if (count == 2) return const <String>['ST', 'ST'];
    if (count == 3) return const <String>['LW', 'ST', 'RW'];
    return List<String>.filled(count, 'ST');
  }

  List<MatchPlayer> _arrangeGroupForLine(List<MatchPlayer> group, int bucket) {
    if (group.length <= 1 || bucket == 0) return group;

    if (bucket == 2 && group.length == 3) {
      return <MatchPlayer>[group[1], group[2], group[0]];
    }

    if (bucket == 3 && group.length == 3) {
      return <MatchPlayer>[group[2], group[1], group[0]];
    }

    return group;
  }

  List<Player> _mapPlayersForTeam(List<MatchPlayer> xiList) {
    final limited = xiList.take(11).toList();
    if (limited.isEmpty) return const <Player>[];

    final gk = <MatchPlayer>[];
    final defs = <MatchPlayer>[];
    final mids = <MatchPlayer>[];
    final fwds = <MatchPlayer>[];

    for (final p in limited) {
      final b = _lineBucket(p);
      if (b == 0) {
        gk.add(p);
      } else if (b == 1) {
        defs.add(p);
      } else if (b == 3) {
        fwds.add(p);
      } else {
        mids.add(p);
      }
    }

    if (gk.isEmpty) {
      if (defs.isNotEmpty) {
        gk.add(defs.removeAt(0));
      } else if (mids.isNotEmpty) {
        gk.add(mids.removeAt(0));
      } else if (fwds.isNotEmpty) {
        gk.add(fwds.removeAt(0));
      }
    }

    final orderedPlayers = <MatchPlayer>[];
    final orderedCodes = <String>[];

    void addGroup(List<MatchPlayer> group, int bucket) {
      final arranged = _arrangeGroupForLine(group, bucket);
      final codes = _codesForLine(arranged.length, bucket);
      for (var i = 0; i < arranged.length; i++) {
        orderedPlayers.add(arranged[i]);
        orderedCodes.add(codes[i]);
      }
    }

    addGroup(gk, 0);
    addGroup(defs, 1);
    addGroup(mids, 2);
    addGroup(fwds, 3);

    return List<Player>.generate(orderedPlayers.length, (idx) {
      final p = orderedPlayers[idx];
      return Player(
        name: _formatPitchPlayerName(p.name),
        number: p.number ?? 0,
        positionName: orderedCodes[idx],
      );
    });
  }

  String _normalizeFormation(String? rawFormation) {
    final cleaned = (rawFormation ?? '').trim();
    if (RegExp(r'^\d(-\d){2,3}$').hasMatch(cleaned)) {
      return cleaned;
    }
    return '4-3-3';
  }

  TeamLineup _buildTeamLineup({
    required String teamName,
    required String? formation,
    required Color primaryColor,
    required Color secondaryColor,
    required List<MatchPlayer> xiList,
  }) {
    final cleanName = teamName.trim().isNotEmpty ? teamName.trim() : 'Equipo';
    final normFormation = _normalizeFormation(formation);
    final code = cleanName.length >= 2
        ? cleanName.substring(0, 2).toUpperCase()
        : cleanName.toUpperCase();
    return TeamLineup(
      teamName: cleanName,
      teamLogo: code,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      formation: normFormation,
      coach: '',
      players: _mapPlayersForTeam(xiList),
    );
  }

  List<_SubstituteItem> _extractSubstitutes(
    MatchDetail detail,
    List<_EnrichedPlayer> subsMeta,
    String sideKey,
  ) {
    final subbedInMinutes = <String, int?>{};
    for (final inc in detail.incidents) {
      if (inc.side != sideKey) continue;
      if (!inc.type.toLowerCase().contains('sub')) continue;
      final inName = (inc.playerIn ?? '').trim().toLowerCase();
      if (inName.isNotEmpty) {
        subbedInMinutes[inName] = inc.minute;
      }
    }

    final itemsByKey = <String, _SubstituteItem>{};

    for (final entry in subsMeta) {
      final p = entry.player;
      final clean = p.name.trim();
      if (clean.isEmpty) continue;
      final key = clean.toLowerCase();
      itemsByKey[key] = _SubstituteItem(
        name: _formatPitchPlayerName(clean),
        enteredMinute: subbedInMinutes[key],
        rating: entry.rating,
        isCaptain: entry.isCaptain,
      );
    }

    for (final entry in subbedInMinutes.entries) {
      if (!itemsByKey.containsKey(entry.key)) {
        itemsByKey[entry.key] = _SubstituteItem(
          name: _formatPitchPlayerName(entry.key),
          enteredMinute: entry.value,
        );
      }
    }

    return itemsByKey.values.toList();
  }

  Widget _buildCaptainBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppStyles.royalBlue,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'C',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRatingBadge(String rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppStyles.skyTint,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppStyles.borderBlue),
      ),
      child: Text(
        rating,
        style: const TextStyle(
          color: AppStyles.navyDark,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTeamSelectorTab({
    required int index,
    required String teamName,
    required String? logoUrl,
    required bool isHome,
  }) {
    final isSelected = _selectedLineupSide == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedLineupSide = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppStyles.royalBlue : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppStyles.royalBlue : AppStyles.borderBlue,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              _buildTeamShield(logoUrl, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      teamName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : AppStyles.navyDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isHome
                              ? Icons.home_rounded
                              : Icons.flight_takeoff_rounded,
                          size: 13,
                          color: isSelected
                              ? AppStyles.skyTint
                              : AppStyles.cobaltAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isHome ? 'Local' : 'Visitante',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppStyles.skyTint
                                : AppStyles.subtitleStyle.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLineupsTab(_MatchDetailBundle bundle) {
    final detail = bundle.detail;
    final isHome = _selectedLineupSide == 0;
    final xiList = isHome ? detail.homeXi : detail.awayXi;
    final subsMeta = isHome ? bundle.homeSubsMeta : bundle.awaySubsMeta;
    final sideKey = isHome ? 'home' : 'away';
    final substitutes = _extractSubstitutes(detail, subsMeta, sideKey);

    final homeLineup = _buildTeamLineup(
      teamName: detail.homeTeam,
      formation: detail.homeFormation,
      primaryColor: AppStyles.royalBlue,
      secondaryColor: AppStyles.primaryLight,
      xiList: detail.homeXi,
    );

    final awayLineup = _buildTeamLineup(
      teamName: detail.awayTeam,
      formation: detail.awayFormation,
      primaryColor: AppStyles.navyDark,
      secondaryColor: AppStyles.cobaltAccent,
      xiList: detail.awayXi,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        Row(
          children: [
            _buildTeamSelectorTab(
              index: 0,
              teamName: detail.homeTeam,
              logoUrl: widget.match.homeLogo,
              isHome: true,
            ),
            const SizedBox(width: 8),
            _buildTeamSelectorTab(
              index: 1,
              teamName: detail.awayTeam,
              logoUrl: widget.match.awayLogo,
              isHome: false,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (xiList.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'Alineación no disponible para este equipo.',
                style: AppStyles.subtitleStyle,
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 580,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: DynamicLineupScreen(
                backgroundColor: AppStyles.iceSurface,
                fieldType: FieldType.standard,
                team1: homeLineup,
                team2: awayLineup,
                singleTeamMode: true,
                singleTeamIndex: _selectedLineupSide,
                nameLabelStyle: NameLabelStyle.badge,
                showTeamSelector: false,
                showFormationInfo: true,
                enableSwapPosition: false,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Suplentes', style: AppStyles.cardTitleStyle),
          const SizedBox(height: 6),
          if (substitutes.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Sin suplentes registrados para este equipo.',
                  style: AppStyles.subtitleStyle,
                ),
              ),
            )
          else
            ...substitutes.map((sub) {
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: const CircleAvatar(
                    radius: 14,
                    backgroundColor: AppStyles.skyTint,
                    child: Icon(
                      Icons.event_seat_rounded,
                      size: 16,
                      color: AppStyles.royalBlue,
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          sub.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyles.cardTitleStyle.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (sub.isCaptain) ...[
                        const SizedBox(width: 6),
                        _buildCaptainBadge(),
                      ],
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (sub.rating != null) ...[
                        _buildRatingBadge(sub.rating!),
                        if (sub.enteredMinute != null) const SizedBox(width: 8),
                      ],
                      if (sub.enteredMinute != null) ...[
                        const Icon(
                          Icons.swap_horiz,
                          size: 18,
                          color: AppStyles.cobaltAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "${sub.enteredMinute}'",
                          style: const TextStyle(
                            color: AppStyles.cobaltAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.match.homeTeam} vs ${widget.match.awayTeam}'),
        ),
        body: FutureBuilder<_MatchDetailBundle>(
          future: _detailFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final _MatchDetailBundle bundle = snapshot.data ??
                _MatchDetailBundle(
                  detail: MatchDetail.fromJson(
                    const <String, dynamic>{},
                    fallbackMatch: widget.match,
                  ),
                  extra: const _MatchExtraInfo(),
                  homeSubsMeta: const <_EnrichedPlayer>[],
                  awaySubsMeta: const <_EnrichedPlayer>[],
                );

            return Column(
              children: [
                _buildHeader(bundle.detail, bundle.extra),
                Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: const TabBar(
                    labelColor: AppStyles.royalBlue,
                    unselectedLabelColor: AppStyles.navyDark,
                    indicatorColor: AppStyles.royalBlue,
                    tabs: [
                      Tab(icon: Icon(Icons.timeline), text: 'Timeline'),
                      Tab(
                        icon: Icon(Icons.stadium_outlined),
                        text: 'Alineaciones',
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildTimelineTab(bundle.detail),
                      _buildLineupsTab(bundle),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MatchExtraInfo {
  const _MatchExtraInfo({
    this.venue,
    this.venueCity,
    this.referee,
    this.timeFormatted,
  });

  final String? venue;
  final String? venueCity;
  final String? referee;
  final String? timeFormatted;
}

class _EnrichedPlayer {
  const _EnrichedPlayer({
    required this.player,
    this.rating,
    this.isCaptain = false,
  });

  final MatchPlayer player;
  final String? rating;
  final bool isCaptain;
}

class _MatchDetailBundle {
  const _MatchDetailBundle({
    required this.detail,
    required this.extra,
    required this.homeSubsMeta,
    required this.awaySubsMeta,
  });

  final MatchDetail detail;
  final _MatchExtraInfo extra;
  final List<_EnrichedPlayer> homeSubsMeta;
  final List<_EnrichedPlayer> awaySubsMeta;
}

class _SubstituteItem {
  const _SubstituteItem({
    required this.name,
    this.enteredMinute,
    this.rating,
    this.isCaptain = false,
  });

  final String name;
  final int? enteredMinute;
  final String? rating;
  final bool isCaptain;
}

class _IncidentVisual {
  const _IncidentVisual({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
}

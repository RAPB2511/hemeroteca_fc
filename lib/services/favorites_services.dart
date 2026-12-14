import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

// Separamos los tipos de favoritos para poder filtrar y mostrar cada uno
// sin mezclar clubes con selecciones nacionales ni competiciones.
enum FavoriteType { league, competition, team, nationalTeam, country, match }

class FavoriteItem {
  const FavoriteItem({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle,
    this.slug,
    this.logoUrl,
  });

  final String id;
  final FavoriteType type;
  final String title;
  final String? subtitle;
  final String? slug;
  final String? logoUrl;

  // toJson y fromJson directos para guardar y recuperar la lista en local.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'subtitle': subtitle,
      'slug': slug,
      'logoUrl': logoUrl,
    };
  }

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    final typeName = (json['type'] ?? 'team').toString();
    FavoriteType parsedType = FavoriteType.team;

    for (final t in FavoriteType.values) {
      if (t.name == typeName) {
        parsedType = t;
        break;
      }
    }

    final rawLogo = json['logoUrl'] ?? json['logo_url'] ?? json['imageUrl'];

    return FavoriteItem(
      id: (json['id'] ?? '').toString(),
      type: parsedType,
      title: (json['title'] ?? '').toString(),
      subtitle: json['subtitle']?.toString(),
      slug: json['slug']?.toString(),
      logoUrl: rawLogo?.toString(),
    );
  }
}

// Usamos ChangeNotifier para avisar a las pantallas cuando se añade o quita
// un favorito sin complicar la arquitectura con gestores externos.
class FavoritesService extends ChangeNotifier {
  FavoritesService._();

  static final FavoritesService instance = FavoritesService._();

  final List<FavoriteItem> _items = [];
  bool _loaded = false;

  List<FavoriteItem> get items => List.unmodifiable(_items);

  List<FavoriteItem> byType(FavoriteType type) {
    return _items.where((item) => item.type == type).toList();
  }

  // Unifica 'competition' y 'league' bajo la categoría Competiciones
  // para mantener compatibilidad con favoritos antiguos y evitar redundancia.
  List<FavoriteItem> byCompetitions() {
    return _items
        .where(
          (item) =>
              item.type == FavoriteType.competition ||
              item.type == FavoriteType.league,
        )
        .toList();
  }

  bool _sameCategory(FavoriteType a, FavoriteType b) {
    if (a == b) return true;
    final isCompA = a == FavoriteType.league || a == FavoriteType.competition;
    final isCompB = b == FavoriteType.league || b == FavoriteType.competition;
    return isCompA && isCompB;
  }

  String _normalizeTitle(String? title) {
    return (title ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  bool _matchesExisting(
    FavoriteItem existing, {
    required FavoriteType type,
    required String id,
    String? title,
  }) {
    if (!_sameCategory(existing.type, type)) return false;

    final cleanId = id.trim();
    final existingId = existing.id.trim();
    if (cleanId.isNotEmpty && existingId.isNotEmpty && existingId == cleanId) {
      return true;
    }

    final normTitle = _normalizeTitle(title);
    final existingTitle = _normalizeTitle(existing.title);
    if (normTitle.isNotEmpty &&
        existingTitle.isNotEmpty &&
        existingTitle == normTitle) {
      return true;
    }

    return false;
  }

  // Carga los favoritos guardados en disco para mantenerlos entre sesiones.
  Future<void> loadFavorites() async {
    if (_loaded) return;
    _loaded = true;

    try {
      final file = await _favoritesFile();
      if (!await file.exists()) return;

      final content = await file.readAsString();
      final decoded = jsonDecode(content);
      if (decoded is List) {
        _items.clear();
        for (final entry in decoded) {
          if (entry is Map) {
            _items.add(FavoriteItem.fromJson(Map<String, dynamic>.from(entry)));
          }
        }
        notifyListeners();
      }
    } catch (_) {
      // Si el archivo no existe o hay error de lectura, empezamos limpio.
    }
  }

  bool isFavorite(FavoriteType type, String id, {String? title}) {
    return _items.any(
      (item) => _matchesExisting(item, type: type, id: id, title: title),
    );
  }

  Future<void> toggleFavorite(FavoriteItem item) async {
    await loadFavorites();

    final index = _items.indexWhere(
      (existing) => _matchesExisting(
        existing,
        type: item.type,
        id: item.id,
        title: item.title,
      ),
    );

    if (index >= 0) {
      _items.removeAt(index);
    } else {
      _items.add(item);
    }

    notifyListeners();
    await _saveFavorites();
  }

  // Guardamos en un JSON dentro de la carpeta de documentos de la app
  // usando path_provider para no depender de bases de datos externas.
  Future<File> _favoritesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/hemeroteca_favorites.json');
  }

  Future<void> _saveFavorites() async {
    try {
      final file = await _favoritesFile();
      final jsonList = _items.map((e) => e.toJson()).toList();
      await file.writeAsString(jsonEncode(jsonList));
    } catch (_) {
      // Evitamos romper la UI si falla la escritura en disco.
    }
  }
}

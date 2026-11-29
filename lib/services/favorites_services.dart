import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

// Separamos los tipos de favoritos para poder filtrar y mostrar cada uno
// sin mezclar clubes con selecciones nacionales ni ligas con competiciones.
enum FavoriteType { league, competition, team, nationalTeam, country, match }

class FavoriteItem {
  const FavoriteItem({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle,
    this.slug,
  });

  final String id;
  final FavoriteType type;
  final String title;
  final String? subtitle;
  final String? slug;

  // toJson y fromJson directos para guardar y recuperar la lista en local.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'subtitle': subtitle,
      'slug': slug,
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

    return FavoriteItem(
      id: (json['id'] ?? '').toString(),
      type: parsedType,
      title: (json['title'] ?? '').toString(),
      subtitle: json['subtitle']?.toString(),
      slug: json['slug']?.toString(),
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

  // Carga los favoritos guardados en disco para mantenerlos entre sesiones
  // (en Receptari trabajábamos con datos de sesión/API; aquí persiste en JSON local).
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

  bool isFavorite(FavoriteType type, String id) {
    return _items.any((item) => item.type == type && item.id == id);
  }

  Future<void> toggleFavorite(FavoriteItem item) async {
    await loadFavorites();

    final index = _items.indexWhere(
      (existing) => existing.type == item.type && existing.id == item.id,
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
// Centralizo la gestión de favoritos en un servicio observable (ChangeNotifier) para que cualquier pantalla o tarjeta reaccione al instante al añadir o quitar favoritos.
// Separo los favoritos por categoría (ligas, competiciones, equipos, selecciones, países o partidos) y expongo una vista conjunta para poder filtrarlos fácilmente.
// Mantengo la lógica de favoritos desacoplada de la UI para facilitar la reutilización y evitar duplicar estado entre pantallas.

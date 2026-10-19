import 'dart:convert';

import 'package:damier/core/engine/move.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sauvegarde automatique de la partie en cours.
/// On enregistre les réglages + la liste des coups : la partie est rejouée
/// à la reprise, ce qui reconstruit aussi l'historique pour « Annuler ».
class GameStorage {
  GameStorage(this._prefs);

  static const _key = 'savedGame.v1';

  final SharedPreferences _prefs;

  Future<void> save(GameConfig config, List<Move> moves) {
    final data = config.copyWith(initialMoves: moves).toJson();
    return _prefs.setString(_key, jsonEncode(data));
  }

  GameConfig? load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      final config =
          GameConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return config.initialMoves.isEmpty ? null : config;
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() => _prefs.remove(_key);
}

import 'dart:convert';

import 'package:damier/core/ai/ai_level.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Outcome { win, loss, draw }

/// Compteurs de parties. Clés : `five.computer.hard.win`, `three.friend.games`...
class StatsService extends ChangeNotifier {
  StatsService(this._prefs) {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _data.addAll(decoded.map((k, v) => MapEntry(k, v as int)));
      } catch (_) {
        // données illisibles : on repart de zéro
      }
    }
  }

  static const _key = 'stats.v1';

  final SharedPreferences _prefs;
  final Map<String, int> _data = {};

  int _get(String key) => _data[key] ?? 0;

  void _bump(String key) {
    _data[key] = _get(key) + 1;
  }

  Future<void> _save() async {
    await _prefs.setString(_key, jsonEncode(_data));
    notifyListeners();
  }

  void recordVsComputer(GameVariant v, AiLevel level, Outcome outcome) {
    _bump('${v.name}.computer.${level.name}.${outcome.name}');
    _save();
  }

  void recordFriendGame(GameVariant v) {
    _bump('${v.name}.friend.games');
    _save();
  }

  int vsComputer(GameVariant v, Outcome outcome, {AiLevel? level}) {
    if (level != null) {
      return _get('${v.name}.computer.${level.name}.${outcome.name}');
    }
    var total = 0;
    for (final l in AiLevel.values) {
      total += _get('${v.name}.computer.${l.name}.${outcome.name}');
    }
    return total;
  }

  int friendGames(GameVariant v) => _get('${v.name}.friend.games');

  int totalGames(GameVariant v) =>
      vsComputer(v, Outcome.win) +
      vsComputer(v, Outcome.loss) +
      vsComputer(v, Outcome.draw) +
      friendGames(v);

  Future<void> reset() async {
    _data.clear();
    await _save();
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ce que l'on sait d'un puzzle pour ce joueur.
class PuzzleRecord {
  const PuzzleRecord({
    this.solved = false,
    this.solvedClean = false,
    this.wrongMoves = 0,
    this.hints = 0,
    this.solutionViewed = false,
  });

  /// Le puzzle a été résolu au moins une fois.
  final bool solved;

  /// Résolu au moins une fois sans erreur ni indice.
  final bool solvedClean;

  /// Total des coups faux joués (toutes tentatives confondues).
  final int wrongMoves;

  /// Total des indices demandés.
  final int hints;

  /// La solution a déjà été affichée.
  final bool solutionViewed;

  PuzzleRecord copyWith({
    bool? solved,
    bool? solvedClean,
    int? wrongMoves,
    int? hints,
    bool? solutionViewed,
  }) {
    return PuzzleRecord(
      solved: solved ?? this.solved,
      solvedClean: solvedClean ?? this.solvedClean,
      wrongMoves: wrongMoves ?? this.wrongMoves,
      hints: hints ?? this.hints,
      solutionViewed: solutionViewed ?? this.solutionViewed,
    );
  }

  Map<String, dynamic> toJson() => {
        's': solved,
        'c': solvedClean,
        'w': wrongMoves,
        'h': hints,
        'v': solutionViewed,
      };

  factory PuzzleRecord.fromJson(Map<String, dynamic> json) => PuzzleRecord(
        solved: json['s'] == true,
        solvedClean: json['c'] == true,
        wrongMoves: (json['w'] as int?) ?? 0,
        hints: (json['h'] as int?) ?? 0,
        solutionViewed: json['v'] == true,
      );
}

/// Progression dans les puzzles, sauvegardée comme les statistiques.
class PuzzleProgressService extends ChangeNotifier {
  PuzzleProgressService(this._prefs) {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((id, value) {
        _records[id] =
            PuzzleRecord.fromJson(Map<String, dynamic>.from(value as Map));
      });
    } catch (_) {
      // données illisibles : on repart de zéro
      _records.clear();
    }
  }

  static const _key = 'puzzles.v1';

  final SharedPreferences _prefs;
  final Map<String, PuzzleRecord> _records = {};

  PuzzleRecord recordOf(String id) => _records[id] ?? const PuzzleRecord();

  bool isSolved(String id) => recordOf(id).solved;

  /// Puzzle réussi : ajoute la tentative (erreurs et indices) au cumul.
  Future<void> recordSolved(
    String id, {
    required int wrongMoves,
    required int hints,
  }) {
    final old = recordOf(id);
    final clean = wrongMoves == 0 && hints == 0;
    _records[id] = old.copyWith(
      solved: true,
      solvedClean: old.solvedClean || clean,
      wrongMoves: old.wrongMoves + wrongMoves,
      hints: old.hints + hints,
    );
    return _commit();
  }

  /// La solution a été affichée : ce n'est pas une réussite.
  Future<void> recordSolutionViewed(String id) {
    _records[id] = recordOf(id).copyWith(solutionViewed: true);
    return _commit();
  }

  Future<void> reset() {
    _records.clear();
    return _commit();
  }

  Future<void> _commit() async {
    notifyListeners();
    await _prefs.setString(
      _key,
      jsonEncode(_records.map((id, record) => MapEntry(id, record.toJson()))),
    );
  }
}

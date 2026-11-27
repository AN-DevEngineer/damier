import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/features/game/move_animation.dart';
import 'package:flutter/foundation.dart';

/// Une case proposée au joueur.
class TargetHint {
  const TargetHint(
    this.position, {
    required this.isCapture,
    this.isHint = false,
  });

  final Position position;
  final bool isCapture;

  /// Case désignée par un indice (puzzles) : le plateau la met en évidence.
  final bool isHint;
}

/// Tout ce que le plateau (`BoardView`) lit et envoie.
///
/// `BoardView` ne connaît que cette interface : une partie
/// (`GameController`) et, plus tard, un puzzle l'implémentent chacun à leur
/// manière. Chaque changement doit être signalé aux écouteurs
/// (`notifyListeners`).
abstract interface class BoardDriver implements Listenable {
  Board get board;

  /// Camp affiché en bas : le plateau est tourné de 180° pour les blancs.
  Player get bottomSide;

  /// Dernier coup à animer (ou `null`).
  MoveAnimation? get animation;

  /// Dernier coup joué, pour la surbrillance.
  Move? get lastMove;

  /// Pion actuellement sélectionné.
  Position? get origin;

  /// Vrai si une prise est obligatoire pour le joueur au trait.
  bool get mustCapture;

  /// Pions qui ont au moins un coup (signalés quand une prise est obligatoire).
  Set<Position> get movableOrigins;

  /// Cases déjà atteintes pendant une rafle en cours (départ exclu).
  List<Position> get trail;

  /// Destinations à afficher.
  List<TargetHint> get targets;

  /// Le joueur touche une case.
  void onCellTap(Position p);
}
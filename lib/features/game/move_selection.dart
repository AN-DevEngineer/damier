import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/features/game/board_driver.dart';

/// Ce qui s'est passé quand le joueur a touché une case.
enum SelectionOutcome {
  /// Rien à faire.
  ignored,

  /// La sélection a changé (pion choisi, ou étape d'une rafle) : redessiner.
  changed,

  /// La sélection a été annulée : redessiner.
  cleared,

  /// Le coup est terminé : voir [SelectionResult.move].
  completed,

  /// Toucher refusé : voir [SelectionResult.message].
  rejected,
}

class SelectionResult {
  const SelectionResult._(this.outcome, {this.move, this.message});

  static const SelectionResult ignored =
      SelectionResult._(SelectionOutcome.ignored);
  static const SelectionResult changed =
      SelectionResult._(SelectionOutcome.changed);
  static const SelectionResult cleared =
      SelectionResult._(SelectionOutcome.cleared);

  factory SelectionResult.completed(Move move) =>
      SelectionResult._(SelectionOutcome.completed, move: move);

  factory SelectionResult.rejected(String message) =>
      SelectionResult._(SelectionOutcome.rejected, message: message);

  final SelectionOutcome outcome;
  final Move? move;
  final String? message;
}

/// Construit un coup case par case : le joueur touche un pion, puis chaque
/// case d'arrivée (une seule pour un déplacement, plusieurs pour une rafle).
///
/// Logique pure (aucun import Flutter, aucun effet de bord) : elle lit
/// `GameState.legalMoves` et ne décide jamais elle-même de ce qui est légal.
/// Le contrôleur qui l'utilise s'occupe des effets (vibration, message,
/// redessin, coup joué).
class MoveSelection {
  static const String occupiedMessage = 'Cette case est occupée';
  static const String finishChainMessage = 'Terminez la rafle avec le même pion';
  static const String mustCaptureMessage =
      'Prise obligatoire : jouez un pion qui peut prendre';
  static const String blockedMessage = 'Ce pion ne peut pas bouger';

  Position? _origin;
  List<Move> _candidates = [];
  int _step = 0;

  /// Pion sélectionné.
  Position? get origin => _origin;

  /// Vrai quand une rafle est commencée mais pas terminée.
  bool get isMidChain => _step > 0;

  /// Cases déjà atteintes pendant une rafle en cours (hors case de départ).
  List<Position> get trail {
    if (_step == 0 || _candidates.isEmpty) return const [];
    return _candidates.first.path.sublist(1, _step + 1);
  }

  void clear() {
    _origin = null;
    _candidates = [];
    _step = 0;
  }

  /// Phase de pose du 3x3 : les coups sont des placements.
  static bool isPlacementPhase(GameState state) =>
      state.legalMoves.isNotEmpty && state.legalMoves.first.isPlacement;

  /// Une prise est obligatoire (toutes les possibilités sont des prises).
  static bool mustCapture(GameState state) =>
      state.legalMoves.isNotEmpty && state.legalMoves.first.isCapture;

  /// Pions qui ont au moins un coup (vide pendant la phase de pose).
  static Set<Position> movableOrigins(GameState state) {
    if (isPlacementPhase(state)) return const {};
    return state.legalMoves.map((m) => m.from).toSet();
  }

  /// Cases à afficher comme destinations possibles.
  List<TargetHint> targets(GameState state) {
    if (isPlacementPhase(state)) {
      return state.legalMoves
          .map((m) => TargetHint(m.to, isCapture: false))
          .toList();
    }
    if (_candidates.isEmpty) return const [];
    final seen = <Position, bool>{};
    for (final m in _candidates) {
      if (m.path.length > _step + 1) {
        final p = m.path[_step + 1];
        seen[p] = (seen[p] ?? false) || m.isCapture;
      }
    }
    return seen.entries
        .map((e) => TargetHint(e.key, isCapture: e.value))
        .toList();
  }

  /// Le joueur touche la case [p].
  SelectionResult tap(Position p, GameState state) {
    final legal = state.legalMoves;
    if (legal.isEmpty) return SelectionResult.ignored;

    // Phase de placement (3x3).
    if (isPlacementPhase(state)) {
      final move = _first(legal, (m) => m.to == p);
      return move != null
          ? SelectionResult.completed(move)
          : SelectionResult.rejected(occupiedMessage);
    }

    // Choix de la prochaine case du coup en cours.
    if (_candidates.isNotEmpty) {
      final next = _candidates
          .where((m) => m.path.length > _step + 1 && m.path[_step + 1] == p)
          .toList();
      if (next.isNotEmpty) {
        _candidates = next;
        _step++;
        final done = _first(next, (m) => m.path.length == _step + 1);
        if (done != null) {
          clear();
          return SelectionResult.completed(done);
        }
        return SelectionResult.changed;
      }
      if (_step > 0) return SelectionResult.rejected(finishChainMessage);
    }

    // Sélection d'un pion.
    final piece = state.board.at(p);
    if (piece != null && piece.owner == state.turn) {
      final moves = legal.where((m) => m.from == p).toList();
      if (moves.isEmpty) {
        clear();
        return SelectionResult.rejected(
          mustCapture(state) ? mustCaptureMessage : blockedMessage,
        );
      }
      if (_origin == p && _step == 0) {
        clear();
        return SelectionResult.cleared;
      }
      _origin = p;
      _candidates = moves;
      _step = 0;
      return SelectionResult.changed;
    }

    // Touche ailleurs : on désélectionne.
    if (_origin != null) {
      clear();
      return SelectionResult.cleared;
    }
    return SelectionResult.ignored;
  }

  static Move? _first(Iterable<Move> moves, bool Function(Move) test) {
    for (final m in moves) {
      if (test(m)) return m;
    }
    return null;
  }
}
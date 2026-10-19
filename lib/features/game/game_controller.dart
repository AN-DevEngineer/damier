import 'dart:async';

import 'package:damier/core/ai/ai_runner.dart';
import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/services/stats_service.dart';
import 'package:flutter/foundation.dart';

/// Le dernier coup joué, pour que le plateau l'anime.
class MoveAnimation {
  const MoveAnimation({
    required this.id,
    required this.move,
    required this.before,
  });

  final int id;
  final Move move;

  /// Plateau AVANT le coup (pour dessiner les pièces prises qui disparaissent).
  final Board before;
}

/// Une case proposée au joueur.
class TargetHint {
  const TargetHint(this.position, {required this.isCapture});

  final Position position;
  final bool isCapture;
}

/// Orchestre une partie : sélection, coups, annulation, IA, sauvegarde, stats.
///
/// Le joueur construit son coup case par case : il touche un pion, puis chaque
/// case d'atterrissage (une seule pour un déplacement, plusieurs pour une rafle).
/// Tous les coups légaux viennent de `GameState.legalMoves`.
class GameController extends ChangeNotifier {
  GameController({required this.config, required this.services}) {
    rules = config.variant.rules;
    _state = rules.initialState();
    for (final move in config.initialMoves) {
      _history.add(_state);
      _moves.add(move);
      _state = rules.apply(_state, move);
    }
  }

  final GameConfig config;
  final AppServices services;
  late final GameRules rules;

  late GameState _state;
  final List<GameState> _history = []; // _history[i] = état avant _moves[i]
  final List<Move> _moves = [];

  // Sélection en cours.
  Position? _origin;
  List<Move> _candidates = [];
  int _step = 0;

  // IA.
  bool _aiThinking = false;
  int _generation = 0;

  // Animation et messages.
  MoveAnimation? _animation;
  int _animationSerial = 0;
  String? _notice;
  Timer? _noticeTimer;

  bool _statsRecorded = false;
  bool _disposed = false;

  // ---------------------------------------------------------------------------
  // Lecture de l'état
  // ---------------------------------------------------------------------------

  GameState get state => _state;
  Board get board => _state.board;
  GameResult? get result => _state.result;
  bool get isOver => _state.isOver;
  bool get aiThinking => _aiThinking;
  MoveAnimation? get animation => _animation;
  String? get notice => _notice;
  Position? get origin => _origin;
  int get movesPlayed => _moves.length;
  Move? get lastMove => _moves.isEmpty ? null : _moves.last;

  bool get isHumanTurn =>
      !isOver &&
      (config.mode == OpponentMode.friend || _state.turn == config.humanSide);

  bool get isPlacementPhase =>
      _state.legalMoves.isNotEmpty && _state.legalMoves.first.isPlacement;

  bool get mustCapture =>
      _state.legalMoves.isNotEmpty && _state.legalMoves.first.isCapture;

  bool get isMidChain => _step > 0;

  /// Cases déjà atteintes pendant une rafle en cours (hors case de départ).
  List<Position> get trail {
    if (_step == 0 || _candidates.isEmpty) return const [];
    return _candidates.first.path.sublist(1, _step + 1);
  }

  /// Pions qui ont au moins un coup (utile pour signaler la prise obligatoire).
  Set<Position> get movableOrigins {
    if (!isHumanTurn || isPlacementPhase) return const {};
    return _state.legalMoves.map((m) => m.from).toSet();
  }

  /// Cases à afficher comme destinations possibles.
  List<TargetHint> get targets {
    if (!isHumanTurn || _aiThinking) return const [];
    if (isPlacementPhase) {
      return _state.legalMoves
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

  bool get canUndo => !isOver && !_aiThinking && _undoIndex() >= 0;

  // ---------------------------------------------------------------------------
  // Entrées utilisateur
  // ---------------------------------------------------------------------------

  /// À appeler une fois l'écran affiché (lance l'IA si c'est à elle de jouer).
  void start() {
    _runAiIfNeeded();
  }

  void onCellTap(Position p) {
    if (!isHumanTurn || _aiThinking) return;
    final legal = _state.legalMoves;
    if (legal.isEmpty) return;

    // Phase de placement (3x3).
    if (isPlacementPhase) {
      final move = _first(legal, (m) => m.to == p);
      if (move != null) {
        _commit(move);
      } else {
        _flash('Cette case est occupée');
      }
      return;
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
          _commit(done);
        } else {
          services.settings.tap();
          notifyListeners();
        }
        return;
      }
      if (_step > 0) {
        _flash('Terminez la rafle avec le même pion');
        return;
      }
    }

    // Sélection d'un pion.
    final piece = _state.board.at(p);
    if (piece != null && piece.owner == _state.turn) {
      final moves = legal.where((m) => m.from == p).toList();
      if (moves.isEmpty) {
        _clearSelection();
        _flash(mustCapture
            ? 'Prise obligatoire : jouez un pion qui peut prendre'
            : 'Ce pion ne peut pas bouger');
        return;
      }
      if (_origin == p && _step == 0) {
        _clearSelection();
        notifyListeners();
        return;
      }
      _origin = p;
      _candidates = moves;
      _step = 0;
      services.settings.tap();
      notifyListeners();
      return;
    }

    // Touche ailleurs : on désélectionne.
    if (_origin != null) {
      _clearSelection();
      notifyListeners();
    }
  }

  void undo() {
    final index = _undoIndex();
    if (index < 0 || isOver) return;
    _generation++;
    _aiThinking = false;
    _state = _history[index];
    _history.removeRange(index, _history.length);
    _moves.removeRange(index, _moves.length);
    _animation = null;
    _clearSelection();
    _persist();
    notifyListeners();
  }

  void restart() {
    _generation++;
    _aiThinking = false;
    _state = rules.initialState();
    _history.clear();
    _moves.clear();
    _animation = null;
    _statsRecorded = false;
    _clearSelection();
    services.storage.clear();
    notifyListeners();
    _runAiIfNeeded();
  }

  // ---------------------------------------------------------------------------
  // Interne
  // ---------------------------------------------------------------------------

  /// Index (dans l'historique) de l'état vers lequel « Annuler » revient :
  /// le dernier où c'était au joueur humain de jouer.
  int _undoIndex() {
    for (var i = _history.length - 1; i >= 0; i--) {
      if (config.mode == OpponentMode.friend ||
          _history[i].turn == config.humanSide) {
        return i;
      }
    }
    return -1;
  }

  Move? _first(Iterable<Move> moves, bool Function(Move) test) {
    for (final m in moves) {
      if (test(m)) return m;
    }
    return null;
  }

  void _clearSelection() {
    _origin = null;
    _candidates = [];
    _step = 0;
  }

  void _commit(Move move) {
    final before = _state;
    _history.add(before);
    _moves.add(move);
    _state = rules.apply(before, move);
    _animation = MoveAnimation(
      id: ++_animationSerial,
      move: move,
      before: before.board,
    );
    _clearSelection();
    services.settings.impact();

    _persist();
    if (_state.isOver) _recordResult();

    notifyListeners();
    _runAiIfNeeded();
  }

  void _persist() {
    if (_state.isOver || _moves.isEmpty) {
      services.storage.clear();
    } else {
      services.storage.save(config, _moves);
    }
  }

  void _recordResult() {
    if (_statsRecorded) return;
    _statsRecorded = true;
    final result = _state.result!;
    if (config.mode == OpponentMode.computer) {
      final outcome = result.winner == null
          ? Outcome.draw
          : (result.winner == config.humanSide ? Outcome.win : Outcome.loss);
      services.stats.recordVsComputer(config.variant, config.level, outcome);
    } else {
      services.stats.recordFriendGame(config.variant);
    }
    services.ads.onGameFinished();
  }

  Future<void> _runAiIfNeeded() async {
    if (config.mode != OpponentMode.computer) return;
    if (_state.isOver || _state.turn == config.humanSide || _aiThinking) return;

    final generation = _generation;
    final snapshot = _state;
    _aiThinking = true;
    notifyListeners();

    final started = DateTime.now();
    Move move;
    try {
      move = await AiRunner.pick(
        variant: config.variant,
        state: snapshot,
        level: config.level,
      );
    } catch (_) {
      move = snapshot.legalMoves.first;
    }

    // Petite pause pour que le coup du joueur reste lisible.
    const minThink = Duration(milliseconds: 650);
    final elapsed = DateTime.now().difference(started);
    if (elapsed < minThink) await Future<void>.delayed(minThink - elapsed);

    if (_disposed || generation != _generation) return;
    _aiThinking = false;
    _commit(move);
  }

  void _flash(String text) {
    _notice = text;
    services.settings.warn();
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(milliseconds: 2200), () {
      _notice = null;
      if (!_disposed) notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _noticeTimer?.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:damier/core/ai/ai_runner.dart';
import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_result.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/engine/rules.dart';
import 'package:damier/features/game/board_driver.dart';
import 'package:damier/features/game/game_config.dart';
import 'package:damier/features/game/move_animation.dart';
import 'package:damier/features/game/move_selection.dart';
import 'package:damier/services/app_services.dart';
import 'package:damier/services/stats_service.dart';
import 'package:flutter/foundation.dart';

/// Orchestre une partie : sélection, coups, annulation, IA, sauvegarde, stats.
///
/// Le joueur construit son coup case par case (voir [MoveSelection]) : il touche
/// un pion, puis chaque case d'atterrissage (une seule pour un déplacement,
/// plusieurs pour une rafle). Tous les coups légaux viennent de
/// `GameState.legalMoves`.
class GameController extends ChangeNotifier implements BoardDriver {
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

  // Sélection en cours (construction du coup case par case).
  final MoveSelection _selection = MoveSelection();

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
  @override
  Board get board => _state.board;
  GameResult? get result => _state.result;
  bool get isOver => _state.isOver;
  bool get aiThinking => _aiThinking;
  @override
  MoveAnimation? get animation => _animation;
  String? get notice => _notice;
  @override
  Position? get origin => _selection.origin;
  int get movesPlayed => _moves.length;
  @override
  Move? get lastMove => _moves.isEmpty ? null : _moves.last;

  /// Camp affiché en bas de l'écran.
  @override
  Player get bottomSide => config.bottomSide;

  bool get isHumanTurn =>
      !isOver &&
      (config.mode == OpponentMode.friend || _state.turn == config.humanSide);

  bool get isPlacementPhase => MoveSelection.isPlacementPhase(_state);

  @override
  bool get mustCapture => MoveSelection.mustCapture(_state);

  bool get isMidChain => _selection.isMidChain;

  /// Cases déjà atteintes pendant une rafle en cours (hors case de départ).
  @override
  List<Position> get trail => _selection.trail;

  /// Pions qui ont au moins un coup (utile pour signaler la prise obligatoire).
  @override
  Set<Position> get movableOrigins {
    if (!isHumanTurn) return const {};
    return MoveSelection.movableOrigins(_state);
  }

  /// Cases à afficher comme destinations possibles.
  @override
  List<TargetHint> get targets {
    if (!isHumanTurn || _aiThinking) return const [];
    return _selection.targets(_state);
  }

  bool get canUndo => !isOver && !_aiThinking && _undoIndex() >= 0;

  // ---------------------------------------------------------------------------
  // Entrées utilisateur
  // ---------------------------------------------------------------------------

  /// À appeler une fois l'écran affiché (lance l'IA si c'est à elle de jouer).
  void start() {
    _runAiIfNeeded();
  }

  @override
  void onCellTap(Position p) {
    if (!isHumanTurn || _aiThinking) return;
    final tapResult = _selection.tap(p, _state);
    switch (tapResult.outcome) {
      case SelectionOutcome.ignored:
        return;
      case SelectionOutcome.changed:
        services.settings.tap();
        notifyListeners();
      case SelectionOutcome.cleared:
        notifyListeners();
      case SelectionOutcome.completed:
        _commit(tapResult.move!);
      case SelectionOutcome.rejected:
        _flash(tapResult.message!);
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

  void _clearSelection() => _selection.clear();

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
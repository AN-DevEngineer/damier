import 'dart:async';

import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/game_state.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';
import 'package:damier/core/puzzles/notation.dart';
import 'package:damier/core/puzzles/puzzle.dart';
import 'package:damier/core/puzzles/puzzle_runner.dart';
import 'package:damier/features/game/board_driver.dart';
import 'package:damier/features/game/move_animation.dart';
import 'package:damier/features/game/move_selection.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter/foundation.dart';

/// Où en est le puzzle.
enum PuzzlePhase {
  /// Les coups d'amorce sont rejoués sous les yeux du joueur.
  intro,

  /// C'est au joueur de trouver le coup.
  playing,

  /// L'adversaire répond automatiquement.
  opponent,

  /// La solution est rejouée automatiquement.
  revealing,

  /// Le joueur a réussi.
  solved,

  /// La solution a été affichée jusqu'au bout (ce n'est pas une réussite).
  revealed,
}

/// Fait vivre un puzzle : rejoue l'amorce, juge chaque coup du joueur d'après
/// l'arbre de solution, joue les réponses de l'adversaire, donne des indices.
///
/// Comme [GameController], c'est un [BoardDriver] : le même plateau l'affiche.
/// Aucune règle n'est réécrite ici : tout passe par `PuzzleRunner.rules`.
class PuzzleController extends ChangeNotifier implements BoardDriver {
  PuzzleController({
    required this.puzzle,
    required this.services,
    this.stepDelay = const Duration(milliseconds: 650),
  }) {
    var state = PuzzleRunner.rules.stateFor(
      Notation.boardFromDiagram(puzzle.diagram),
      puzzle.turn,
    );
    _startState = state;
    Move? last;
    for (final text in puzzle.history) {
      final move = Notation.findMove(state.legalMoves, text);
      if (move == null) {
        throw StateError('Coup d’amorce illégal ($text) dans ${puzzle.id}');
      }
      state = PuzzleRunner.rules.apply(state, move);
      last = move;
    }
    _readyState = state;
    _readyLastMove = last;
    _state = _startState;
    _node = puzzle.solution;
  }

  static const String wrongMoveMessage = 'Ce n’est pas le bon coup. Réessayez.';
  static const String useSolutionMessage =
      'Plus d’indice : touchez « Solution » pour voir le coup';

  final Puzzle puzzle;
  final AppServices services;

  /// Pause entre deux coups joués automatiquement.
  final Duration stepDelay;

  late final GameState _startState;
  late final GameState _readyState;
  Move? _readyLastMove;

  late GameState _state;
  late PuzzleNode _node;
  PuzzlePhase _phase = PuzzlePhase.intro;
  final MoveSelection _selection = MoveSelection();

  MoveAnimation? _animation;
  int _animationSerial = 0;
  Move? _lastMove;

  Timer? _timer;
  Timer? _noticeTimer;
  String? _notice;

  int _wrongMoves = 0;
  int _hintsUsed = 0;
  int _hintLevel = 0;
  Move? _hintMove;
  bool _solvedClean = false;
  bool _disposed = false;

  // ---------------------------------------------------------------------------
  // Lecture de l'état
  // ---------------------------------------------------------------------------

  PuzzlePhase get phase => _phase;
  String? get notice => _notice;
  int get wrongMoves => _wrongMoves;
  int get hintsUsed => _hintsUsed;
  int get hintLevel => _hintLevel;

  /// Réussi sans erreur ni indice (valable une fois le puzzle résolu).
  bool get solvedClean => _solvedClean;

  bool get isMidChain => _selection.isMidChain;
  bool get acceptingInput => _phase == PuzzlePhase.playing;
  bool get isFinished =>
      _phase == PuzzlePhase.solved || _phase == PuzzlePhase.revealed;

  @override
  Board get board => _state.board;

  @override
  Player get bottomSide => puzzle.playerSide;

  @override
  MoveAnimation? get animation => _animation;

  @override
  Move? get lastMove => _lastMove;

  @override
  Position? get origin => _selection.origin;

  @override
  bool get mustCapture => acceptingInput && MoveSelection.mustCapture(_state);

  @override
  Set<Position> get movableOrigins =>
      acceptingInput ? MoveSelection.movableOrigins(_state) : const {};

  @override
  List<Position> get trail => _selection.trail;

  @override
  List<TargetHint> get targets {
    if (!acceptingInput) return const [];
    final base = _selection.targets(_state);
    final destination = _hintDestination();
    if (destination == null) return base;
    return [
      for (final t in base)
        TargetHint(
          t.position,
          isCapture: t.isCapture,
          isHint: t.position == destination,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Entrées
  // ---------------------------------------------------------------------------

  /// À appeler une fois l'écran affiché : rejoue l'amorce puis passe la main.
  void start() {
    if (puzzle.history.isEmpty) {
      _state = _readyState;
      _lastMove = _readyLastMove;
      _enterNode(puzzle.solution);
      return;
    }
    _phase = PuzzlePhase.intro;
    notifyListeners();
    _scheduleIntro(0);
  }

  @override
  void onCellTap(Position p) {
    if (!acceptingInput) return;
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
        _judge(tapResult.move!);
      case SelectionOutcome.rejected:
        _flash(tapResult.message!);
    }
  }

  /// Indice en deux temps : d'abord le pion à jouer, puis sa destination.
  void hint() {
    if (!acceptingInput) return;
    final node = _node;
    if (node is! PlayerTurn) return;
    if (_hintLevel >= 2) {
      _flash(useSolutionMessage);
      return;
    }
    _hintMove ??= Notation.findMove(_state.legalMoves, node.options.keys.first);
    final hintMove = _hintMove;
    if (hintMove == null) return;
    _hintLevel++;
    _hintsUsed++;
    _selection.clear();
    _selection.tap(hintMove.from, _state);
    notifyListeners();
  }

  /// Rejoue la solution jusqu'au bout. Ce n'est pas une réussite.
  void showSolution() {
    if (_phase != PuzzlePhase.playing && _phase != PuzzlePhase.opponent) return;
    _timer?.cancel();
    _noticeTimer?.cancel();
    _notice = null;
    _hintLevel = 0;
    _hintMove = null;
    _selection.clear();
    _phase = PuzzlePhase.revealing;
    notifyListeners();
    _autoSolve(_node);
  }

  /// Revient à la position de départ du joueur (sans rejouer l'amorce).
  /// Le compte des erreurs et des indices est conservé.
  void restart() {
    _timer?.cancel();
    _noticeTimer?.cancel();
    _notice = null;
    _state = _readyState;
    _lastMove = _readyLastMove;
    _animation = null;
    _selection.clear();
    _enterNode(puzzle.solution);
  }

  // ---------------------------------------------------------------------------
  // Interne
  // ---------------------------------------------------------------------------

  void _scheduleIntro(int index) {
    _timer?.cancel();
    _timer = Timer(stepDelay, () {
      if (_disposed) return;
      if (index >= puzzle.history.length) {
        _enterNode(puzzle.solution);
        return;
      }
      _playText(puzzle.history[index]);
      _scheduleIntro(index + 1);
    });
  }

  void _enterNode(PuzzleNode node) {
    _node = node;
    _hintLevel = 0;
    _hintMove = null;
    switch (node) {
      case PuzzleEnd():
        _finishSolved();
      case OpponentReply(:final move, :final next):
        _phase = PuzzlePhase.opponent;
        notifyListeners();
        _timer?.cancel();
        _timer = Timer(stepDelay, () {
          if (_disposed) return;
          _playText(move);
          _enterNode(next);
        });
      case PlayerTurn():
        _phase = PuzzlePhase.playing;
        notifyListeners();
    }
  }

  /// Juge le coup que le joueur vient de terminer.
  void _judge(Move move) {
    final node = _node;
    if (node is! PlayerTurn) return;

    PuzzleNode? next;
    for (final entry in node.options.entries) {
      final expected = Notation.findMove(_state.legalMoves, entry.key);
      if (expected == move) {
        next = entry.value;
        break;
      }
    }

    if (next == null) {
      _wrongMoves++;
      _selection.clear();
      _flash(wrongMoveMessage);
      return;
    }

    _noticeTimer?.cancel();
    _notice = null;
    services.settings.impact();
    _play(move);
    _enterNode(next);
  }

  void _finishSolved() {
    _phase = PuzzlePhase.solved;
    _solvedClean = _wrongMoves == 0 && _hintsUsed == 0;
    services.puzzles.recordSolved(
      puzzle.id,
      wrongMoves: _wrongMoves,
      hints: _hintsUsed,
    );
    _wrongMoves = 0;
    _hintsUsed = 0;
    notifyListeners();
  }

  void _autoSolve(PuzzleNode node) {
    _node = node;
    switch (node) {
      case PuzzleEnd():
        _phase = PuzzlePhase.revealed;
        services.puzzles.recordSolutionViewed(puzzle.id);
        notifyListeners();
      case OpponentReply(:final move, :final next):
        _timer = Timer(stepDelay, () {
          if (_disposed) return;
          _playText(move);
          _autoSolve(next);
        });
      case PlayerTurn(:final options):
        final key = options.keys.first;
        _timer = Timer(stepDelay, () {
          if (_disposed) return;
          _playText(key);
          _autoSolve(options[key]!);
        });
    }
  }

  /// Case désignée par le 2e indice, selon l'avancement de la rafle.
  Position? _hintDestination() {
    final hintMove = _hintMove;
    if (_hintLevel < 2 || hintMove == null) return null;
    if (_selection.origin != hintMove.from) return null;
    final index = _selection.trail.length + 1;
    if (index >= hintMove.path.length) return null;
    return hintMove.path[index];
  }

  void _play(Move move) {
    final before = _state;
    _state = PuzzleRunner.rules.apply(before, move);
    _lastMove = move;
    _animation = MoveAnimation(
      id: ++_animationSerial,
      move: move,
      before: before.board,
    );
    _selection.clear();
    notifyListeners();
  }

  void _playText(String text) {
    final move = Notation.findMove(_state.legalMoves, text);
    if (move == null) {
      throw StateError('Coup illégal ($text) dans ${puzzle.id}');
    }
    _play(move);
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
    _timer?.cancel();
    _noticeTimer?.cancel();
    super.dispose();
  }
}

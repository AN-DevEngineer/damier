import 'piece.dart';
import 'player.dart';
import 'position.dart';

/// Une pièce avec sa position.
class PlacedPiece {
  final Position position;
  final Piece piece;

  const PlacedPiece(this.position, this.piece);
}

/// Plateau carré. Les cases sont stockées dans une liste à plat.
/// Un plateau n'est jamais modifié : `update` en renvoie un nouveau.
class Board {
  final int size;
  final List<Piece?> _cells;

  Board._(this.size, this._cells);

  factory Board.empty(int size) =>
      Board._(size, List<Piece?>.filled(size * size, null));

  /// Reconstruit un plateau depuis `encode()` ('.', 'w', 'W', 'b', 'B').
  factory Board.decode(int size, String text) {
    final cells = List<Piece?>.filled(size * size, null);
    for (var i = 0; i < size * size; i++) {
      switch (text[i]) {
        case 'w':
          cells[i] = const Piece(Player.white);
        case 'W':
          cells[i] = const Piece(Player.white, isKing: true);
        case 'b':
          cells[i] = const Piece(Player.black);
        case 'B':
          cells[i] = const Piece(Player.black, isKing: true);
      }
    }
    return Board._(size, cells);
  }

  int indexOf(Position p) => p.row * size + p.col;

  bool inBounds(int row, int col) =>
      row >= 0 && row < size && col >= 0 && col < size;

  Piece? at(Position p) => _cells[p.row * size + p.col];

  Piece? atRC(int row, int col) => _cells[row * size + col];

  bool isEmpty(Position p) => _cells[p.row * size + p.col] == null;

  /// Renvoie une copie du plateau après application de `edit`.
  Board update(void Function(List<Piece?> cells) edit) {
    final copy = List<Piece?>.of(_cells);
    edit(copy);
    return Board._(size, copy);
  }

  Iterable<PlacedPiece> piecesOf(Player player) sync* {
    for (var i = 0; i < _cells.length; i++) {
      final piece = _cells[i];
      if (piece != null && piece.owner == player) {
        yield PlacedPiece(Position(i ~/ size, i % size), piece);
      }
    }
  }

  Iterable<PlacedPiece> get allPieces sync* {
    for (var i = 0; i < _cells.length; i++) {
      final piece = _cells[i];
      if (piece != null) {
        yield PlacedPiece(Position(i ~/ size, i % size), piece);
      }
    }
  }

  int count(Player player) {
    var n = 0;
    for (final piece in _cells) {
      if (piece != null && piece.owner == player) n++;
    }
    return n;
  }

  int countKings(Player player) {
    var n = 0;
    for (final piece in _cells) {
      if (piece != null && piece.owner == player && piece.isKing) n++;
    }
    return n;
  }

  int get pieceCount {
    var n = 0;
    for (final piece in _cells) {
      if (piece != null) n++;
    }
    return n;
  }

  String encode() {
    final buffer = StringBuffer();
    for (final piece in _cells) {
      if (piece == null) {
        buffer.write('.');
      } else if (piece.owner == Player.white) {
        buffer.write(piece.isKing ? 'W' : 'w');
      } else {
        buffer.write(piece.isKing ? 'B' : 'b');
      }
    }
    return buffer.toString();
  }

  @override
  String toString() {
    final text = encode();
    final lines = <String>[];
    for (var r = 0; r < size; r++) {
      lines.add(text.substring(r * size, (r + 1) * size));
    }
    return lines.join('\n');
  }
}

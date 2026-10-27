import 'package:damier/core/engine/board.dart';
import 'package:damier/core/engine/move.dart';
import 'package:damier/core/engine/piece.dart';
import 'package:damier/core/engine/player.dart';
import 'package:damier/core/engine/position.dart';

/// Notation des cases et des coups du damier 5×5, VUE DES BLANCS :
/// colonnes a à e de gauche à droite, rangées 1 à 5 de bas en haut
/// (comme à l'écran quand les blancs sont en bas).
///
/// - Case : `b2`.
/// - Déplacement : `b2-a2`.
/// - Prise ou rafle : le départ, puis chaque case d'arrivée, séparés par `x` :
///   `c5xc3xc1xe1xe4`.
///
/// Schéma d'un plateau : 5 chaînes de 5 caractères, de la rangée 5 à la rangée 1
/// et de la colonne a à la colonne e.
/// `.` vide, `B` pion blanc, `N` pion noir, `b` dame blanche, `n` dame noire.
class Notation {
  const Notation._();

  static const String files = 'abcde';

  /// `b2` -> Position. Lève une [FormatException] si le texte est invalide.
  static Position square(String text) {
    final file = text.length == 2 ? files.indexOf(text[0]) : -1;
    final rank = text.length == 2 ? int.tryParse(text[1]) : null;
    if (file < 0 || rank == null || rank < 1 || rank > 5) {
      throw FormatException('Case invalide : "$text"');
    }
    return Position(rank - 1, 4 - file);
  }

  static String squareName(Position p) => '${files[4 - p.col]}${p.row + 1}';

  /// `b2-a2` ou `c5xc3xc1` -> liste de cases (départ compris).
  static List<Position> path(String text) {
    final parts = text.split(RegExp('[-x]'));
    if (parts.length < 2) throw FormatException('Coup invalide : "$text"');
    return [for (final part in parts) square(part)];
  }

  /// Écrit un coup : `b2-a2` pour un déplacement, `c5xc3xc1` pour une prise.
  static String moveName(Move move) {
    final names = move.path.map(squareName).toList();
    return names.join(move.isCapture ? 'x' : '-');
  }

  /// Trouve, parmi les coups légaux, celui qui suit exactement ce chemin.
  static Move? findMove(Iterable<Move> legal, String text) {
    final wanted = path(text);
    for (final move in legal) {
      if (_samePath(move.path, wanted)) return move;
    }
    return null;
  }

  static bool _samePath(List<Position> a, List<Position> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Schéma -> plateau (voir la description de la classe).
  static Board boardFromDiagram(List<String> rows) {
    if (rows.length != 5) {
      throw const FormatException('Le schéma doit avoir 5 rangées');
    }
    return Board.empty(5).update((cells) {
      for (var i = 0; i < 5; i++) {
        final row = rows[i];
        if (row.length != 5) {
          throw FormatException('Rangée invalide : "$row"');
        }
        for (var j = 0; j < 5; j++) {
          final Piece? piece = switch (row[j]) {
            '.' => null,
            'B' => const Piece(Player.white),
            'b' => const Piece(Player.white, isKing: true),
            'N' => const Piece(Player.black),
            'n' => const Piece(Player.black, isKing: true),
            _ => throw FormatException('Symbole invalide : "${row[j]}"'),
          };
          cells[(4 - i) * 5 + (4 - j)] = piece;
        }
      }
    });
  }

  /// Plateau -> schéma (l'inverse de [boardFromDiagram]).
  static List<String> diagramFromBoard(Board board) {
    return [
      for (var i = 0; i < 5; i++)
        [for (var j = 0; j < 5; j++) _symbol(board.atRC(4 - i, 4 - j))].join(),
    ];
  }

  static String _symbol(Piece? piece) {
    if (piece == null) return '.';
    if (piece.owner == Player.white) return piece.isKing ? 'b' : 'B';
    return piece.isKing ? 'n' : 'N';
  }
}

import 'player.dart';

/// Un pion ou une dame. Immuable : on ne modifie jamais une pièce,
/// on en crée une nouvelle (ex. `promoted`).
class Piece {
  final Player owner;
  final bool isKing;

  const Piece(this.owner, {this.isKing = false});

  Piece get promoted => isKing ? this : Piece(owner, isKing: true);

  @override
  bool operator ==(Object other) =>
      other is Piece && other.owner == owner && other.isKing == isKing;

  @override
  int get hashCode => Object.hash(owner, isKing);

  @override
  String toString() => '${owner.name}${isKing ? 'K' : ''}';
}

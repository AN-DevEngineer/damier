import 'player.dart';
import 'position.dart';

/// Un coup COMPLET d'un joueur.
///
/// - Placement (damier 3x3) : `path` contient une seule case.
/// - Déplacement simple : `path` = [départ, arrivée].
/// - Prise / rafle : `path` = [départ, atterrissage 1, atterrissage 2, ...]
///   et `captured` liste les pièces prises, dans l'ordre.
class Move {
  final Player player;
  final List<Position> path;
  final List<Position> captured;
  final bool isPlacement;

  const Move({
    required this.player,
    required this.path,
    this.captured = const [],
    this.isPlacement = false,
  });

  factory Move.placement(Player player, Position at) =>
      Move(player: player, path: [at], isPlacement: true);

  Position get from => path.first;
  Position get to => path.last;
  bool get isCapture => captured.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'p': player == Player.white ? 0 : 1,
        'path': path.map((e) => e.toJson()).toList(),
        'cap': captured.map((e) => e.toJson()).toList(),
        'pl': isPlacement,
      };

  factory Move.fromJson(Map<String, dynamic> json) => Move(
        player: json['p'] == 0 ? Player.white : Player.black,
        path: (json['path'] as List)
            .map((e) => Position.fromJson(e as List))
            .toList(),
        captured: (json['cap'] as List)
            .map((e) => Position.fromJson(e as List))
            .toList(),
        isPlacement: json['pl'] as bool,
      );

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.player == player &&
      other.isPlacement == isPlacement &&
      _same(other.path, path) &&
      _same(other.captured, captured);

  @override
  int get hashCode => Object.hash(player, isPlacement, Object.hashAll(path));

  static bool _same(List<Position> a, List<Position> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() => isPlacement
      ? '${player.name} pose ${path.first}'
      : '${player.name} ${path.join('->')}'
          '${isCapture ? ' x${captured.length}' : ''}';
}

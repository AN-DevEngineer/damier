/// Une case du plateau (ligne, colonne), indexée à partir de 0.
class Position {
  final int row;
  final int col;

  const Position(this.row, this.col);

  List<int> toJson() => [row, col];

  factory Position.fromJson(List<dynamic> json) =>
      Position(json[0] as int, json[1] as int);

  @override
  bool operator ==(Object other) =>
      other is Position && other.row == row && other.col == col;

  @override
  int get hashCode => row * 31 + col;

  @override
  String toString() => '($row,$col)';
}

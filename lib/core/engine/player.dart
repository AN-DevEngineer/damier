/// Les deux camps. Remplace l'ancien usage de `Color` dans le moteur.
enum Player {
  white,
  black;

  Player get opponent => this == Player.white ? Player.black : Player.white;

  String get label => this == Player.white ? 'Blancs' : 'Noirs';

  /// Sens d'avance sur l'axe des lignes : les blancs descendent (0 -> n-1),
  /// les noirs remontent (n-1 -> 0).
  int get forward => this == Player.white ? 1 : -1;
}

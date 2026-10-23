import 'package:damier/app/theme/app_theme.dart';
import 'package:damier/core/variants/variant.dart';
import 'package:damier/shared/widgets/surface_card.dart';
import 'package:flutter/material.dart';

class _Section {
  const _Section(this.title, this.body);
  final String title;
  final String body;
}

/// Texte des règles. À garder synchronisé avec `FiveRules` / `ThreeRules`.
const Map<GameVariant, List<_Section>> _rules = {
  GameVariant.five: [
    _Section(
      'But du jeu',
      'Prendre toutes les pièces adverses, ou les bloquer pour qu\'elles ne puissent plus jouer.',
    ),
    _Section(
      'Mise en place',
      'Chaque camp a 12 pions. La case du centre est vide. Les blancs commencent.',
    ),
    _Section(
      'Les pions',
      'Un pion avance d\'une case tout droit ou sur le côté. Il ne recule jamais. '
          'Il prend en sautant par-dessus un pion adverse, devant lui ou sur le côté, '
          'vers une case vide.',
    ),
    _Section(
      'Les dames',
      'Un pion qui atteint la dernière rangée devient dame tout de suite, même au '
          'milieu d\'une rafle, et poursuit alors comme dame. La dame se déplace en ligne '
          'droite, dans les quatre directions, sur autant de cases libres qu\'elle veut. '
          'Elle prend à distance et peut se poser sur n\'importe quelle case libre derrière '
          'la pièce prise. Un joueur qui n\'a plus qu\'un pion le voit devenir dame.',
    ),
    _Section(
      'Prise obligatoire, choix libre',
      'Si vous pouvez prendre, vous devez le faire. Vous choisissez la prise : rien '
          'n\'oblige à prendre le plus de pièces possible. Une fois la prise commencée, '
          'continuez avec le même pion tant qu\'une autre prise est possible. Les pièces '
          'prises ne quittent le plateau qu\'à la fin du coup : on ne peut ni les '
          'sauter deux fois, ni passer dessus.',
    ),
    _Section(
      'Fin de partie',
      'Victoire si l\'adversaire n\'a plus de pièce ou ne peut plus jouer. '
          'Match nul s\'il reste un pion contre un pion sans prise possible, '
          'ou après 40 coups de dames sans prise.',
    ),
  ],
  GameVariant.three: [
    _Section(
      'But du jeu',
      'Aligner vos 3 pions sur une ligne qui passe par le centre, ou bloquer l\'adversaire.',
    ),
    _Section(
      '1. Poser les pions',
      'À tour de rôle, chacun pose ses 3 pions sur une case libre. Les blancs commencent. '
          'Un alignement réussi pendant la pose gagne tout de suite.',
    ),
    _Section(
      '2. Déplacer les pions',
      'Ensuite on déplace un pion d\'une case, vers une case libre voisine, le long des '
          'lignes du plateau. Les diagonales relient seulement le centre et les coins.',
    ),
    _Section(
      'Lignes gagnantes',
      'Les deux diagonales, la ligne du milieu et la colonne du milieu. '
          'Trois pions alignés sur un bord ne comptent pas.',
    ),
    _Section(
      'Fin de partie',
      'Victoire par alignement, ou si l\'adversaire est bloqué. '
          'Match nul après 40 déplacements sans vainqueur.',
    ),
  ],
};

/// Les règles d'un jeu sous forme de panneaux lisibles.
class RulesContent extends StatelessWidget {
  const RulesContent({super.key, required this.variant});

  final GameVariant variant;

  @override
  Widget build(BuildContext context) {
    final sections = _rules[variant]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in sections) ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, style: AppText.title),
                const SizedBox(height: 6),
                Text(s.body, style: AppText.body.copyWith(color: AppColors.ivoryDim)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Règles dans une feuille modale (depuis l'écran de jeu).
void showRulesSheet(BuildContext context, GameVariant variant) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.walnut,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
            child: Text(variant.title, style: AppText.display.copyWith(fontSize: 28)),
          ),
          RulesContent(variant: variant),
        ],
      ),
    ),
  );
}

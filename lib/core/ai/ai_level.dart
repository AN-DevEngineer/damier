enum AiLevel {
  easy,
  medium,
  hard;

  String get label => switch (this) {
        AiLevel.easy => 'Facile',
        AiLevel.medium => 'Moyen',
        AiLevel.hard => 'Difficile',
      };

  String get description => switch (this) {
        AiLevel.easy => 'Fait des erreurs, idéal pour débuter',
        AiLevel.medium => 'Voit quelques coups à l\'avance',
        AiLevel.hard => 'Réfléchit loin, peu d\'erreurs',
      };
}

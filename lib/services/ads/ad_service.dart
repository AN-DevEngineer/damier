import 'package:flutter/widgets.dart';

/// Point d'entrée unique pour la publicité.
/// Tant qu'aucune régie n'est branchée, `NoAdsService` ne fait rien.
/// Plus tard : créer `AdmobService implements AdService` et l'injecter
/// dans `AppServices.load()`.
abstract class AdService {
  /// Bannière à placer en bas d'un écran calme (accueil, profil).
  Widget banner(BuildContext context);

  /// À appeler à la fin d'une partie (interstitiel éventuel).
  Future<void> onGameFinished();
}

class NoAdsService implements AdService {
  const NoAdsService();

  @override
  Widget banner(BuildContext context) => const SizedBox.shrink();

  @override
  Future<void> onGameFinished() async {}
}

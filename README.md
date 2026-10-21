# Damier Duel

Jeu de dames pour Android, écrit avec Flutter, en deux variantes courtes :
**Damier 5×5** et **Trio 3×3**. On joue contre l'ordinateur (trois niveaux) ou
à deux sur le même écran.

Particularité du 5×5 : **la prise est obligatoire, mais le joueur choisit
laquelle**. Rien n'impose de prendre le maximum de pièces, comme sur un vrai
plateau entre amis.

> **Statut** : version 0.1.0, en développement. Testée sur Android en mode
> debug. Le build release a un problème connu (voir
> [Problèmes connus](#problèmes-connus)).

## Les deux jeux

### Damier 5×5

- 12 pions par camp, case centrale vide, les blancs commencent.
- **Pion** : avance d'une case tout droit ou sur le côté, jamais en arrière.
  Il prend en sautant un pion adverse, devant lui ou sur le côté.
- **Dame** : se déplace en ligne droite, dans les quatre directions, sur
  autant de cases libres qu'elle veut. Elle prend à distance et peut se poser
  sur n'importe quelle case libre derrière la pièce prise.
- **Prise obligatoire, choix libre** : si une prise est possible, on doit
  prendre, mais on choisit parmi toutes les prises (prise simple ou rafle).
  Une rafle commencée se termine avec le même pion.
- **Les pièces prises quittent le plateau à la fin du coup.** Pendant une
  rafle, on ne peut ni les sauter deux fois, ni passer dessus, ni s'y poser.
- **Promotion** : un pion qui atteint la dernière rangée devient dame
  immédiatement, même au milieu d'une rafle. Il poursuit alors comme dame et
  choisit sa case d'arrivée.
- **Règle maison** : un joueur qui n'a plus qu'un pion le voit promu en dame.
- **Fin de partie** : victoire si l'adversaire n'a plus de pièce ou ne peut
  plus jouer. Nulle s'il reste un pion contre un pion sans prise possible, ou
  après 40 coups de dames sans prise.

### Trio 3×3

- 3 pions par camp. On pose d'abord ses pions à tour de rôle (les blancs
  commencent), puis on les déplace d'une case le long des lignes du plateau.
  Les diagonales relient seulement le centre et les coins.
- **Victoire** : 3 pions alignés sur une ligne qui passe par le centre (les
  deux diagonales, la ligne et la colonne du milieu), ou adversaire bloqué.
- **Nulle** : après 40 déplacements sans vainqueur.

Ces règles sont aussi affichées dans l'application (onglet *Règles*) et
implémentées dans `lib/core/variants/`. Un changement de règle doit toujours
être accompagné d'un test (voir [Tests](#tests)).

## Fonctionnalités

- Deux variantes, contre l'ordinateur ou à deux.
- IA à trois niveaux (voir ci-dessous), qui réfléchit en arrière-plan sans
  figer l'écran.
- Coup construit case par case, avec mise en évidence des destinations et des
  prises obligatoires.
- Animations des déplacements, des rafles et des pièces prises.
- Annulation du dernier coup.
- Sauvegarde automatique de la partie en cours, avec reprise depuis l'accueil.
- Statistiques (victoires, défaites, nulles, parties à deux).
- Trois thèmes de plateau : Noyer, Ardoise, Émeraude. Pions dessinés en code,
  sans image.
- Vibrations et aides visuelles réglables.

### Niveaux de l'ordinateur

| Niveau | 5×5 | 3×3 |
|---|---|---|
| Facile | 1 coup d'avance, 35 % de coups au hasard | idem |
| Moyen | 3 coups, 8 % d'erreurs | 4 coups, 8 % d'erreurs |
| Difficile | jusqu'à 8 coups, 1,8 s maximum | jusqu'à 9 coups, 1,8 s maximum |

## Démarrer

### Prérequis

- Flutter 3.47 (canal stable), Dart 3.13
- JDK 17 (nécessaire à Gradle pour le build Android)
- Un téléphone Android avec le débogage USB activé, ou un émulateur

### Commandes

```bash
flutter pub get      # dépendances
flutter run          # lance l'application (debug)
flutter test         # tests
flutter analyze      # analyse statique
```

## Architecture

```
lib/
├── main.dart
├── app/                   # application, routes, thèmes
│   └── theme/             # palette, styles, thèmes de plateau
├── core/                  # logique de jeu : Dart pur, aucun import Flutter
│   ├── engine/            # Player, Position, Piece, Board, Move, GameState, GameRules
│   ├── variants/          # five_rules.dart, three_rules.dart, variant.dart
│   └── ai/                # recherche négamax, évaluateurs, niveaux, isolate
├── features/
│   ├── home/              # accueil, réglages avant partie, navigation
│   ├── game/              # contrôleur de partie, écran de jeu, plateau
│   ├── rules/             # page des règles
│   └── profile/           # statistiques et réglages
├── services/              # réglages, statistiques, sauvegarde, publicité
└── shared/widgets/        # boutons, cartes, sélecteurs
test/                      # règles, IA, écran d'accueil
```

Principes :

- **`core/` ne dépend pas de Flutter.** Les règles et l'IA se testent avec de
  simples tests Dart et tournent dans un isolate.
- **États immuables.** Un plateau n'est jamais modifié : chaque coup produit un
  nouvel état. L'IA peut simuler des milliers de coups sans toucher à la partie.
- **`GameState.legalMoves` est la seule source de vérité** pour savoir ce
  qu'on a le droit de jouer. L'interface, l'IA et les tests s'y réfèrent.
- **Un coup est complet.** Un `Move` contient tout le chemin et toutes les
  pièces prises ; l'interface le construit case par case.
- **Sauvegarde par rejeu.** La partie en cours est enregistrée sous forme de
  liste de coups ; à la reprise, ils sont rejoués, ce qui reconstruit aussi
  l'historique pour « Annuler ».
- **Publicité isolée.** Tout passe par `AdService` (`services/ads/`). Aucun
  SDK n'est branché pour l'instant.

## Tests

```bash
flutter test
```

Les tests couvrent notamment : prise obligatoire, prise libre (simple ou
rafle), promotion en cours de rafle avec choix de la case d'arrivée, dame à longue portée, pièces prises qui
bloquent le passage, nulle à un contre un, alignement par le centre au 3×3,
et le fait que l'IA joue toujours un coup légal.

**Règle du projet** : toute modification des règles s'accompagne d'un test qui
reproduit la position en cause, dans son propre commit.

## Build release

```bash
flutter build apk --release --target-platform android-arm64
flutter build appbundle --release --split-debug-info=build/symbols
```

Gardez le dossier `build/symbols` : il sert à relire les rapports de plantage.

### Taille

APK release arm64, mesuré avec `flutter run --release` : **18,9 Mo**. Le moteur
Flutter occupe l'essentiel ; le code de l'application pèse environ 134 Ko. Le
budget visé est de 20 Mo : la marge restante est faible et le SDK de publicité
risque de la dépasser. Mesurer avant et après chaque ajout important
(`flutter build apk --analyze-size --target-platform android-arm64`).

### Avant publication

- Remplacer l'identifiant `com.example.damier` : les identifiants `com.example`
  ne sont pas acceptés sur le Play Store, et il est impossible de le changer
  après publication.
- Configurer la signature de l'application. Ne **jamais** versionner les
  fichiers `*.jks`, `*.keystore` ni `android/key.properties` (déjà dans
  `.gitignore`) ; sauvegarder la clé ailleurs.
- Publier en **AAB** : la taille de téléchargement dépend de l'architecture du
  téléphone.

## Problèmes connus

- **Build release bloqué sur l'écran de démarrage.** Au lancement,
  `SharedPreferences.getInstance()` échoue avec un `NoSuchMethodError`
  (`SharedPreferencesApiRegistrar.getAll`). Le projet utilise
  `shared_preferences_android` 2.5.0, qui ajoute la dépendance `jni`. Le mode
  debug n'est pas touché. Pistes, dans l'ordre :
  1. fixer `shared_preferences_android` à `2.4.28` avec `dependency_overrides` ;
  2. désactiver R8 dans le bloc `release` de `android/app/build.gradle.kts`
     (`isMinifyEnabled = false`, `isShrinkResources = false`) ;
  3. rendre le démarrage robuste (message d'erreur au lieu d'un écran bloqué).

  Statut : non résolu. À régler avant toute publication.

## Feuille de route

- Résoudre le build release (ci-dessus).
- Remplacer les pions dessinés par les images du projet (un seul fichier à
  modifier : `lib/features/game/widgets/piece_view.dart`).
- Publicité (AdMob) derrière `AdService`, avec mesure de l'impact sur la taille.
- Sons.
- Rejeu des parties terminées, défis.

## Conventions

- `main` contient toujours une version qui compile et passe `flutter test`.
- Une branche par chantier (`fix/...`, `feature/...`).
- Avant de fusionner : `flutter analyze && flutter test`.
- Commits petits et décrits : « Corrige la promotion en cours de rafle » plutôt
  que « modifs ».
- Une étiquette `git tag` par version publiée, alignée sur `version:` du
  `pubspec.yaml`.

## Licence

Projet privé, tous droits réservés. (À préciser avant toute diffusion.)
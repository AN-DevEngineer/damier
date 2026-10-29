# Damier Duel

Jeu de dames pour Android, écrit avec Flutter, en deux variantes courtes :
**Damier 5×5** et **Trio 3×3**. On joue contre l'ordinateur (trois niveaux) ou
à deux sur le même écran.

Particularité du 5×5 : **la prise est obligatoire, mais le joueur choisit
laquelle**. Rien n'impose de prendre le maximum de pièces, comme sur un vrai
plateau entre amis.

> **Statut** : version 0.1.0, en développement. Testée sur Android en modes
> debug et release.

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
- **Règle maison du dernier pion** : un joueur qui n'a plus qu'un pion le voit
  promu en dame aussitôt. C'est la signature du jeu : on peut sacrifier ses
  pions un à un pour couronner le dernier, et l'ordinateur sait le faire (voir
  le puzzle « L'avantage du dernier pion »). Inversement, avant de laisser un
  seul pion à l'adversaire, regardez ce que sa dame pourra prendre.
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
- Icône et écran de démarrage personnalisés, cohérents avec la palette.
- Vibrations et aides visuelles réglables.

### Niveaux de l'ordinateur

**Damier 5×5** (recherche négamax, `lib/core/ai/negamax_ai.dart`)

| Niveau    | Comportement                             |
| --------- | ---------------------------------------- |
| Facile    | 1 coup d'avance, 35 % de coups au hasard |
| Moyen     | 3 coups d'avance, 8 % d'erreurs          |
| Difficile | jusqu'à 8 coups d'avance, 1,8 s maximum |

**Trio 3×3** (profils de comportement, `lib/core/ai/three_ai.dart`)

| Niveau    | Comportement                                                                                                                                                                             |
| --------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Facile    | Bloque toujours vos menaces à la pose, puis déplace presque au hasard (parfois un coup réfléchi). Ne prend pas toujours une victoire visible (6 fois sur 10).                        |
| Moyen     | Prend toute victoire visible et construit ses lignes, mais ne bloque vos menaces qu'une fois sur deux environ. Ne regarde que ce que son coup construit pour lui, avec quelques erreurs. |
| Difficile | Jeu parfait (jusqu'à 9 coups d'avance, 1,8 s maximum), avec de rares erreurs plausibles (6 % des coups) : un coup moins bon mais jamais une gaffe immédiate.                           |

Les réglages sont des constantes dans `ThreeProfile` (`three_ai.dart`) et dans
`AiFactory` (`ai_factory.dart`) : probabilité de prendre une victoire, de
bloquer, de jouer au hasard, profondeur de recherche.

## Démarrer

### Prérequis

- Flutter 3.47 (canal stable), Dart 3.13
- JDK 17 (nécessaire à Gradle pour le build Android)
- Un téléphone Android avec le débogage USB activé, ou un émulateur

> **Attention sur Linux** : ne pas installer `adb` via apt (`adb`,
> `android-sdk-platform-tools`). Le paquet système crée un second binaire
> en conflit avec celui du SDK Android, ce qui rend la détection d'appareil
> imprévisible (`flutter doctor` signale « Multiple adb binaries found »).
> Utiliser uniquement `$ANDROID_HOME/platform-tools/adb`. Le paquet
> `android-udev-rules`, en revanche, reste utile pour l'accès USB sans `sudo`
> et peut être installé seul :
> `sudo apt install android-udev-rules`.

### Commandes

```bash
flutter pub get          # dépendances
flutter run              # lance l'application (debug)
flutter run --release    # lance l'application (release, R8 activé)
flutter test             # tests
flutter analyze          # analyse statique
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
│   ├── ai/                # recherche négamax, IA du 3×3, évaluateurs, niveaux, isolate
│   └── puzzles/           # notation, modèle, solveur, vérificateur, catalogue
├── features/
│   ├── home/              # accueil, réglages avant partie, navigation
│   ├── game/              # contrôleur de partie, écran de jeu, plateau
│   ├── rules/             # page des règles
│   └── profile/           # statistiques et réglages
├── services/              # réglages, statistiques, sauvegarde, publicité
└── shared/widgets/        # boutons, cartes, sélecteurs
assets/
└── icon/                  # sources des icônes (lues par les outils, non embarquées)
test/                      # règles, IA, puzzles, écran d'accueil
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
- **Puzzles prouvés par le moteur.** Chaque puzzle est rejoué avec les vraies
  règles dans les tests : si une règle change, les tests nomment les puzzles à
  corriger.
- **Publicité isolée.** Tout passe par `AdService` (`services/ads/`). Aucun
  SDK n'est branché pour l'instant.

## Puzzles (en cours de développement)

**Avancement** : le moteur des puzzles est terminé et testé (notation, modèle,
solveur, vérificateur, catalogue de trois puzzles). Il reste à les rendre
jouables dans l'application (écran de puzzle, onglet *Défis*, progression
sauvegardée), puis à écrire l'outil qui génère des candidats.

Les puzzles vivent dans `lib/core/puzzles/` (Dart pur, sans Flutter). Chacun est
**prouvé par le vrai moteur** dans `test/puzzles/`.

Deux catégories : *Dominer le jeu* (obtenir un avantage matériel garanti) et
*Gagner la partie* (victoire forcée). Chaque puzzle a aussi une difficulté
(débutant, intermédiaire, expert), des thèmes (le dernier pion, sacrifice, punir
une faute, provocation) et une **idée** : l'explication de l'expert.

| Puzzle | Catégorie | Thème | Difficulté |
| ------ | --------- | ----- | ---------- |
| La faute silencieuse | Dominer le jeu | punir, sacrifice | intermédiaire |
| Provoquer l'erreur | Dominer le jeu | provocation, sacrifice | intermédiaire |
| L'avantage du dernier pion | Gagner la partie | le dernier pion, sacrifice | expert |

Les deux premiers exigent la promotion immédiate en rafle ; le troisième exige
la règle du dernier pion. Ils servent donc aussi de tests de ces règles.

### Notation (vue des blancs)

Colonnes a à e de gauche à droite, rangées 1 à 5 de bas en haut, comme à
l'écran quand les blancs sont en bas.

- Déplacement : `b2-a2`.
- Prise ou rafle : départ puis chaque case d'arrivée, séparés par `x` :
  `c5xc3xc1xe1xe4`.
- Schéma : 5 chaînes de 5 caractères, de la rangée 5 à la rangée 1.
  `.` vide, `B` pion blanc, `N` pion noir, `b` dame blanche, `n` dame noire.

### Ajouter un puzzle

1. Dans `puzzle_catalog.dart`, écrire le schéma, les coups d'amorce (`history`),
   le camp du joueur, l'objectif et l'arbre de solution (`PlayerTurn`,
   `OpponentReply`, `PuzzleEnd`).
2. Plusieurs coups acceptés pour une même étape = plusieurs entrées dans
   `PlayerTurn`.
3. Lancer `flutter test test/puzzles` : le vérificateur contrôle la légalité de
   chaque coup, que chaque ligne atteint l'objectif, et qu'aucun coup absent de
   l'arbre ne l'atteint aussi.

Limite connue : un *leurre* (défense naturelle mais fautive de l'adversaire)
n'est pas forcé. Le vérificateur prouve que la ligne marche si l'adversaire
tombe dans le piège ; que le coup de provocation soit le bon relève de l'idée de
l'auteur.

## Tests

```bash
flutter test
```

Les tests couvrent notamment : prise obligatoire, prise libre (simple ou
rafle), promotion en cours de rafle avec choix de la case d'arrivée, dame à
longue portée, pièces prises qui bloquent le passage, nulle à un contre un,
alignement par le centre au 3×3, le comportement des trois niveaux de l'IA du
3×3, la notation des coups, et la preuve de chaque puzzle par le moteur.

**Règle du projet** : toute modification des règles s'accompagne d'un test qui
reproduit la position en cause, dans son propre commit.

## Build release

```bash
flutter build apk --release --target-platform android-arm64
flutter build appbundle --release --split-debug-info=build/symbols
```

Gardez le dossier `build/symbols` : il sert à relire les rapports de plantage.

Le build release s'exécute avec R8 activé (`isMinifyEnabled = true` côté
Gradle). Les règles ProGuard nécessaires sont fournies par les plugins ; il
n'y a rien à ajouter côté projet.

### Icône et écran de démarrage

Icône de lancement (legacy + adaptative) et splash sont générés par
`flutter_launcher_icons` et `flutter_native_splash`, déclarés en
`dev_dependencies`. Configuration complète dans `pubspec.yaml`.

Sources :

- `assets/icon/icon.png` : icône legacy et image du splash ;
- `assets/icon/icon_foreground.png` : calque avant de l'icône adaptative.

Règles à respecter :

- **Ne pas déclarer `assets/icon/` sous `flutter.assets:`.** Les fichiers sont
  lus par les outils au moment de la génération, pas au runtime ; les embarquer
  ajoute plusieurs mégaoctets à l'APK pour rien.
- **Garder les sources à 768×768 px maximum** et les compresser
  (`pngquant --quality=80-95 --ext .png --force --skip-if-larger assets/icon/*.png`).
  Au-delà, les copies générées pour chaque densité d'écran gonflent l'APK.
- **`flutter_launcher_icons` et `flutter_native_splash` restent en
  `dev_dependencies`.** En `dependencies`, leurs dépendances transitives sont
  embarquées dans l'APK.

Régénérer après tout changement d'image :

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter clean
flutter build apk --release --analyze-size --target-platform android-arm64
```

### Taille

APK release arm64, mesuré avec `flutter build apk --analyze-size` :
**19,4 Mo** (contre 18,9 Mo sans icône ni splash personnalisés ; l'écart
correspond aux fichiers natifs générés, c'est attendu).

Décomposition indicative :

| Part                                                | Poids   |
| --------------------------------------------------- | ------- |
| `lib/arm64-v8a` (moteur Flutter + JNI + code app) | ~16 Mo  |
| `res/` (icônes + splash toutes densités)        | ~1,1 Mo |
| `classes.dex`, `resources.arsc`, divers         | ~500 Ko |
| `assets/flutter_assets`                           | ~120 Ko |

Le moteur Flutter occupe l'essentiel ; le code de l'application pèse environ
134 Ko. Le budget visé est de **20 Mo**. La marge est mince et le SDK de
publicité risque de la dépasser. Mesurer avant et après chaque ajout important :

```bash
flutter build apk --release --analyze-size --target-platform android-arm64
```

Si la taille déborde : réduire les sources d'icône/splash (voir ci-dessus),
ou simplifier le splash (logo à plat, sans dégradé) pour gagner 1 à 2 Mo.

### Avant publication

- Remplacer l'identifiant `com.example.damier` : les identifiants `com.example`
  ne sont pas acceptés sur le Play Store, et il est impossible de le changer
  après publication.
- Configurer la signature de l'application. Ne **jamais** versionner les
  fichiers `*.jks`, `*.keystore` ni `android/key.properties` (déjà dans
  `.gitignore`) ; sauvegarder la clé ailleurs.
- Publier en **AAB** : la taille de téléchargement dépend de l'architecture du
  téléphone.

## Points à surveiller

- **`shared_preferences_android` est épinglé** à `^2.5.2` en dépendance
  directe, en contournement d'un bug de la 2.5.0 avec R8 (voir
  [Correctif 1](#correctif-1--démarrage-bloqué-en-release)). Ne pas retirer
  cette ligne sans vérifier que
  `flutter pub deps | grep shared_preferences_android` n'affiche plus la
  version 2.5.0 en transitif.
- **Taille de l'APK** proche du budget : mesurer avant chaque ajout lourd.
- **Les puzzles dépendent des règles** (promotion immédiate en rafle, règle du
  dernier pion, retrait des pièces prises). Si l'une change, `flutter test`
  nomme les puzzles à corriger.

## Correctifs appliqués

Historique synthétique des bugs corrigés et de leurs causes, utile en cas de
régression ou de revue de code.

### Correctif 1 : démarrage bloqué en release

**Symptôme** : `flutter run --release` compile, installe, mais l'application
reste bloquée sur l'écran de démarrage. Log :
`NoSuchMethodError` sur `SharedPreferencesApiRegistrar.getAll(...)`. Le mode
debug n'est pas affecté.

**Cause** : `shared_preferences_android 2.5.0` (tiré transitivement, et qui
ajoute la dépendance `jni`) contient du code Kotlin/JNI dont les classes sont
renommées par R8 au build release. Le plugin n'incluait pas les règles
ProGuard « keep » nécessaires.

**Correctif** : dépendance directe `shared_preferences_android: ^2.5.2` dans
`pubspec.yaml` (les règles correctes sont incluses depuis 2.5.2).

**Alternatives écartées** : rétrograder à 2.4.28 via `dependency_overrides`
(fragile à la prochaine mise à jour de `shared_preferences`) ; désactiver R8
(repousse le problème et gonfle l'APK) ; rendre le démarrage robuste avec un
message d'erreur (utile, mais ne corrige pas la cause).

### Correctif 2 : warning `flutter doctor` « Multiple adb binaries »

**Symptôme** : `flutter doctor` signale deux binaires `adb` en conflit, avec
risque de détection d'appareil imprévisible.

**Cause** : paquet apt `adb` installé en parallèle du SDK Android.

**Correctif** (système, hors projet) :

```bash
adb kill-server
sudo apt remove adb
sudo apt-mark manual android-udev-rules   # préserve l'accès USB sans sudo
sudo apt autoremove
```

**Vérification** : `which -a adb` doit afficher un seul chemin, celui du SDK.

### Correctif 3 : APK passé de 18,9 à 30,6 Mo

**Symptôme** : ajout des icônes et du splash, puis APK release qui double
presque de taille.

**Causes** :

1. `assets/icon/` déclaré sous `flutter.assets:` : sources embarquées (~3 Mo).
2. Outils en `dependencies` au lieu de `dev_dependencies` : dépendances
   transitives incluses.
3. Sources PNG non compressées (1,7 Mo et 1,1 Mo pour du 1254×1254), recopiées
   pour chaque densité d'écran.

**Correctif** : retrait de l'asset, déplacement des outils en
`dev_dependencies`, compression `pngquant`, redimensionnement à 768×768.

**Résultat** : 30,6 Mo → **19,4 Mo**.

## Feuille de route

1. **Défis (puzzles)** : extraire la sélection des coups et le plateau pour les
   réutiliser (jalon 2), puis écran de puzzle et onglet *Défis* (jalons 3 et 4),
   outil de génération de candidats (jalon 5), nouveaux puzzles (jalon 6).
2. Remplacer les pions dessinés par les images du projet (un seul fichier à
   modifier : `lib/features/game/widgets/piece_view.dart`).
3. Solidité avant publication : écran d'erreur au démarrage, intégration
   continue, nouvel identifiant d'application, signature.
4. Publicité (AdMob) derrière `AdService`, avec mesure de l'impact sur la taille.
5. Sons, rejeu des parties terminées, mode analyse.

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
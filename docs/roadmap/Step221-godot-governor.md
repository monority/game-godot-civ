# Step221 — Godot : gouverneur de base, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « Il faudrait
peut-être qu'on programme aussi une IA, parce qu'on en aura une plus tard. On
peut faire une IA basique qu'on code de manière intelligente, optimisée, avec
des fonctions modulaires, structurée pour qu'elle joue et qu'elle puisse voir
si le jeu est correct ou pas. » Branche `features/godot-governor` (empilée sur
`features/godot-construction-queue`, `e0550e1`), un commit, non poussé.

## Temps 1 — Plan

- **But** : une IA de base joue le village de l'âge 1 avec les mêmes commandes
  que le joueur, et vérifie après chaque tick que la partie reste saine.
- **Structure modulaire** (`godot/application/governor/`, une question par
  module, fonctions pures autant que possible) :
  - `ColonyReads` (82 l.) : lit la colonie — compte par type (chantiers
    compris ou actifs), lits réels et visés, nourriture nominale, mobilisable
    (bornée par la terre encore à portée) et terre restante à portée, eau par
    tick réelle et visée.
  - `GameAudit` (112 l.) : liste les violations d'état (stocks négatifs,
    population ou jauges hors bornes, gisements incohérents, deux bâtiments
    sur une case, bâtiment sur route ou gisement, statut inconnu, poste sans
    emploi doté, route hors carte / bloquée / en double) ; vide = partie
    saine. Lecture seule, ordre déterministe.
  - `SiteFinder` (136 l.) : choisit la case d'un bâtiment, déterministe
    (ordre canonique, aucun tirage) — terre de cueillette ou gibier à portée 2,
    pierre ou bois voisin (portée 1 d'extraction), gisement le plus fourni
    d'abord, puis distance au Centre ; pour un poste sans accès au réseau
    (`Road.access_cells`), rend la case de route orthogonalement voisine
    (`Placement.validate_roads`).
  - `Governor` (111 l.) : un tour = audit, puis le premier manque dans
    l'ordre nourriture (récolte mobilisable, ou réserve de terre à portée sous
    `10 × population`) → eau → toit → pierre (carrière) → bois (camp) ; pose
    la route d'accès si besoin puis le bâtiment via `Commands`. Plafond de
    population `MAX_POPULATION = 16` (paramétrable). Rend
    `{ok, action, type, cell, road, reason}` ; `idle` sans manque ; refuse
    de jouer un état malade (`action = "audit"`).
  - `GovernorRunner` (37 l.) : allume / éteint (touche `G`), joue un tour
    après chaque tick, rend la ligne joueur à afficher, s'éteint si l'audit
    échoue.
- **Règles** : aucune règle nouvelle de jeu. Toute la loi reste dans le
  domaine (`Placement`, `Commands`, `Simulation`, `JobsAccess`, `Road`,
  `FoodGrounds`, `Residence`, `Production`). Le gouverneur est un joueur.
- **Fichiers** : `godot/application/governor/{colony_reads,game_audit,`
  `site_finder,governor,governor_runner}.gd` (neufs), `godot/ui/action_copy.gd`
  (4 lignes de gouverneur), `godot/main.gd` (touche `G`, tour après chaque
  tick ; 299 lignes), `godot/tests/governor_test.gd` (neuf, 9 tests),
  `godot/tests/scene_test.gd` (+1), `godot/tests/run.gd`.
- **Oracles** : aucune règle portée ne change ; `pnpm run oracle:godot` doit
  rester à 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (143 attendus), oracles sans diff,
  mutations attrapées, capture 1280×800 regardée, structure verte (< 300
  lignes par fichier, < 60 par fonction), aucun âge 2 ou 3, commit non poussé.
- **Limites dites** : plafond de population fixe (16), une pose par tick,
  pas de deuxième camp ni de déménagement, le score départage par terre
  restante, route d'accès non reliée au Centre (règle d'accès actuelle),
  désirs de jeu électoral non modélisés.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) séparer les lectures, l'audit, le
  choix de case et la décision pour que chaque module se teste seul ; (2)
  l'IA doit refuser de jouer un état incohérent et le dire ; (3) aucune règle
  nouvelle, uniquement `Commands` ; (4) choix déterministe (pas de tirage) ;
  (5) garder `main.gd` sous 300 lignes.
- Corrections avant exécution : `ColonyReads` / `GameAudit` / `SiteFinder` /
  `Governor` / `GovernorRunner` séparés, audit branché avant chaque tour et à
  l'allumage, route d'accès posée par `Commands.place_roads`, tests de
  déterminisme et de village sain sur 400 ticks. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-governor` depuis `features/godot-construction-queue`
  (`e0550e1`), dépôt propre.
- Tests de départ : `tests/run.gd` → **133 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `commands.gd`, `placement.gd`, `game_opening.gd`,
  `tick.gd`, `jobs_access.gd`, `jobs.gd`, `manoeuvres.gd`, `road.gd`,
  `network.gd`, `food_grounds.gd`, `extraction.gd`, `production.gd`,
  `residence.gd`, `heating.gd`, `building_content.gd`, `world_content.gd`,
  `main.gd` (285 lignes), `action_copy.gd`, `scene_test.gd`, `run.gd`.
- Écarts trouvés :
  - `main.gd` à 285 lignes : le branchement (allumage, ligne, tour) est sorti
    dans `GovernorRunner` (`application`), la scène n'ajoute que la touche
    `G` et 4 lignes dans `_advance_time` ;
  - `JobsAccess.is_eligible_workplace` exige un bâtiment actif : le choix de
    case lit le réseau d'accès directement (`Road.access_cells` +
    `Network.is_adjacent_to_cells`) ;
  - `Placement.validate_roads` n'interdit pas les gisements : `SiteFinder`
    refuse lui-même une route sur un gisement qui a du stock ;
  - `huntingCamp` et `lumberCamp` coûtent de la pierre à l'âge 1 (seul le
    puits passe à 0) : le premier tour pose la hutte puis le puits, la
    carrière vient après le toit, le camp quand la pierre est là ;
  - première version mesurée sur 400 ticks : la récolte nominale comptait une
    terre vide comme un poste plein ; la terre s'épuisait vers le tick 290, la
    nourriture tombait à 0 au tick 320 et la satisfaction à 35. Écart corrigé
    par `ColonyReads.food_supply_per_tick` (borné par la terre à portée) et
    `food_ground_left` (réserve `10 × population`), avec un test dédié.

## Temps 3 — Plan de correction

- Aucun changement de règle ni de test de loi : uniquement des fichiers neufs
  sous `application/governor/`, 4 lignes dans `ActionCopy`, la touche `G` dans
  `main.gd`.
- Tests : audit sain puis 5 corruptions ; lectures avant/après construction ;
  choix de case (portée, voisinage de gisement, route d'accès valide et
  reliée, déterminisme) ; premier tour nourriture puis eau ; renouvellement de
  la nourriture avant épuisement de la terre ; refus d'état malade ; arrêt en
  cours de partie ; lignes de texte ; village poussé sur 400 ticks (audit vide
  à chaque tour, population au plafond, bâtiments essentiels actifs,
  nourriture renouvelée, satisfaction tenue) ; touche `G` dans la scène.

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; tests de départ relancés : conformes.

## Temps 5 — Exécution

- Pas 1 : `ColonyReads`, `GameAudit` (82 + 112 lignes).
- Pas 2 : `SiteFinder` (136 lignes).
- Pas 3 : `Governor`, `GovernorRunner` (111 + 37 lignes).
- Pas 4 : `ActionCopy` (4 lignes), `main.gd` (touche `G`, 299 lignes).
- Pas 5 : `governor_test.gd` (9 tests), `scene_test.gd` (+1), `run.gd`.
- Vérifié : `--import` code 0 ; `tests/run.gd` → **143 passés, 0 échec**,
  code 0 ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; `npx eslint
  tools/godot` → 0 ; structure verte.
- Sonde temporaire (non commitée), 400 ticks, partie neuve : colonie à
  **16 habitants au tick 21**, satisfaction 100 jusqu'au bout, puis 388 tours
  `idle` ; les huttes se renouvellent quand la terre baisse (3e hutte vers le
  tick 263, 4e vers le tick 310) ; bâtiments finaux : 4 huttes de cueillette,
  2 puits, 4 maisons, 1 carrière, 1 camp de bûcherons ; stocks finaux : 307
  nourriture, 600 eau, 300 bois, 300 pierre. Aucune violation d'audit.

## Temps 6 — Plan de correction / amélioration

- 13 mutations comportementales attrapées puis restaurées (code 1 à chaque) :
  - M1 : `_wants_food` toujours faux → 2 échecs ;
  - M2 : audit sans stock négatif → 3 échecs ;
  - M3 : audit sans double bâtiment → 1 échec ;
  - M4 : `SiteFinder` ne pose plus de route d'accès → 2 échecs ;
  - M5 : `GovernorRunner` ne s'éteint pas sur audit → 1 échec ;
  - M6 : `count_type` compte seulement les actifs → 3 échecs ;
  - M7 : cueillette sans contrainte de terre → 2 échecs ;
  - M8 : ligne d'action sans coordonnées → 1 échec ;
  - M9 : touche `G` sans effet → 1 échec ;
  - M10 : `_wants_water` toujours faux → 2 échecs ;
  - M11 : récolte nominale sans la terre à portée → 1 échec ;
  - M12 : réserve de terre retirée → 1 échec ;
  - M13 : manque de nourriture lu sur le nominal → 2 échecs.
  Une mutation de préférence (`road_cost = 0` dans le score) n'est pas
  attrapée : c'est un départage entre cases déjà valides, pas une règle ; les
  tests ne l'exigent pas.
- Capture 1280×800 regardée avec un état de démonstration temporaire non
  commité (touche `G` simulée et horloge 4×) :
  - image 2 (tick 4) : « Gouverneur pose : Maison (11,11). », village avec
    hutte de cueillette et puits autour du Centre, 5 habitants, 4 nourriture,
    17 bois, satisfaction 96/100 ;
  - image 4 (tick 10) : « Gouverneur pose : Maison (13,11). », 8 habitants,
    22 nourriture, 24 eau, 6 bois, carrière en chantier au pied du massif du
    sud-est (dalle et échafaudage visibles).
- Limites : voir § Temps 1 ; suite possible : sauvegarde de la partie, ou
  gouverneur qui pose des routes reliées au Centre pour raccourcir les
  trajets.

## Vérifié

- Tests Godot : **143 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 13 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0 ; structure verte ; `npx eslint tools/godot` 0.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — IA modulaire (lectures, audit, choix de case,
  décision, branchement), joue avec les commandes du joueur, audite chaque
  tick, refuse un état malade, atteint 16 habitants en 21 ticks et s'y tient
  400 ticks sans violation en renouvelant ses huttes, 13 mutations attrapées,
  limites dites.

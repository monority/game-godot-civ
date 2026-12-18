# Step228 — Godot : route d'accès du gouverneur reliée au village (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Suite de l'audit de code du 17 décembre 2026 (priorité 2) : le
gouverneur posait une seule case de route à côté d'un poste lointain, sans la
relier au réseau du village. Branche `features/godot-access-road` (empilée sur
`features/godot-water-source`, `42938df`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : quand le gouverneur pose un poste de travail hors du réseau
  d'accès, il pose un **chemin de routes relié au Centre** jusqu'à une voisine
  du poste, au lieu d'une case isolée. La règle TS `Road.access_cells` (toutes
  les routes comptent pour la dotation) reste intacte pour les oracles et pour
  le joueur.
- **Règles neuves (Godot seul, application)** :
  - `SiteFinder.Site.road_cells` remplace `road_cell` : liste ordonnée des
    cases de route neuves, du réseau vers le bâtiment, vide si l'accès existe
    déjà ou si le bâtiment n'a pas d'emploi.
  - **Chemin déterministe** : un BFS unique par `find` (contexte `RoadMap`
    partagé par toutes les cases candidates). Les ancres sont les routes
    existantes reliées au Centre (BFS depuis les routes voisines du carré
    d'accès 3×3 du Centre, même graine que `ConstructionTravel._road_depths`)
    et les cases libres voisines du carré du Centre (première route). Le BFS
    traverse les cases libres, dans l'ordre canonique des voisins ; il évite
    les bornes, les cases bloquées, les bâtiments, les routes existantes non
    reliées et les gisements encore fournis. Il choisit la voisine du poste
    de plus courte distance, reconstruit le chemin, puis le valide avec
    `Placement.validate_roads`.
  - **Gouverneur** : `Governor._place` pose toutes les cases du chemin en un
    seul `Commands.place_roads`, puis le bâtiment. `SiteFinder._score` garde
    la préférence pour une case déjà reliée (route à poser = coût fort).
- **Fichiers** : `godot/application/governor/site_finder.gd`,
  `godot/application/governor/governor.gd`,
  `godot/domain/building/construction_travel.gd` (graine du carré d'accès) ;
  tests `governor_test.gd` (mise à jour de l'accès `road_cells`),
  `access_road_test.gd` (neuf), `run.gd` ; fiche et `docs/STATE.md`.
- **Tests prévus** :
  - `SiteFinder.find` sur un poste lointain (carrière) rend un chemin non vide,
    valide, contigu, qui part d'une voisine du Centre et finit voisin du
    poste ; le poser rend le poste éligible et raccourcit le trajet.
  - Gouverneur : après une partie jouée, toutes les routes posées sont
    reliées au Centre (aucune composante isolée) et un poste lointain est
    atteint par une route ; `Governor._place` pose le chemin complet.
  - Cas existants : cueillette près du Centre sans route, déterminisme du
    choix, postes déjà reliés sans route neuve.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (172), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0, structure
  verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations attrapées puis
  restaurées, fiche complétée (temps 2–6), ligne `STATE.md`, commit unique non
  poussé. Aucune capture : pas de changement d'interface (le rendu des routes
  existe déjà).
- **Limites dites** : la règle TS accepte toujours une route isolée pour la
  dotation (le joueur peut en poser une, parité oracle) ; le gouverneur ne
  relie pas une route isolée déjà posée, il la contourne comme un obstacle ;
  le chemin est calculé à l'âge 1 où la route est gratuite (le coût éventuel
  est vérifié par `Placement.validate_roads` avant de rendre le chemin) ;
  pas de sauvegarde.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas modifier
  `Road.access_cells` ni les oracles qui reposent sur « toutes les routes
  comptent » ; (2) un chemin qui s'accroche à un coin du carré du Centre ne
  garantit pas le trajet rapide, car `ConstructionTravel` seed son BFS sur des
  routes voisines du Centre : le chemin doit partir du carré d'accès 3×3 et le
  trajet doit utiliser la même graine ; (3) un BFS par case candidate coûterait
  576 parcours par `find` : calculer la carte une fois par `find` et la
  partager ; (4) `governor_test` attend `road_cell` unique : le mettre à jour
  et couvrir la contiguïté et la connexion au réseau.
- Corrections : contexte `RoadMap` unique par `find` (accès, routes
  existantes, routes reliées, bâtiments, profondeur, parent) ; ancres = routes
  reliées + cases libres voisines du carré d'accès 3×3 du Centre ; graine de
  `ConstructionTravel._road_depths` alignée sur ce carré ; reconstruction par
  parent et validation finale `Placement.validate_roads` ; score inchangé ;
  tests dédiés `access_road_test.gd` ; limite « route isolée du joueur » dite.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-access-road` depuis `features/godot-water-source`
  (`42938df`), arbre de travail propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **170 passés, 0 échec**, code 0 (sortie
  du même jour sur le même `HEAD`, aucun code modifié depuis).
- Oracles de départ : 21 fichiers, aucun diff (`pnpm run oracle:godot`).
  `npx eslint tools/godot` → 0.
- Source lue : `SiteFinder._access_road_cell` prend la première voisine libre
  du poste avec `Placement.validate_roads`, sans vérifier l'adjacence au
  réseau ; `Governor._place` pose cette unique case ; `Road.access_cells`
  compte toutes les routes plus le carré du Centre (parité TS) ;
  `ConstructionTravel._road_depths` seed son BFS depuis les routes voisines
  orthogonales du Centre et ignore les routes non reliées.
- Écarts trouvés :
  - `Site.road_cell` est une seule case : changer en `road_cells` et mettre à
    jour `Governor` et `governor_test` ;
  - un chemin doit rester dans l'ordre contigu et finir voisin du poste pour
    que la dotation (adjacence) et le trajet (routes reliées) soient vrais ;
  - les tests `governor_adaptive_test` posent parfois un bâtiment lointain sans
    poser la route : ils testent le choix/abandon, pas la dotation, et restent
    valables ;
  - le score garde `road_cost = 100000` pour une route à poser : aucun
    changement d'ordre attendu des sites.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précision d'exécution : `RoadMap` est une classe
  interne de `SiteFinder` (accès, routes existantes, routes reliées,
  bâtiments, profondeur, parent) ; le BFS n'est lancé que pour un type avec
  emploi ; un chemin vide après validation est refusé.
- Mettre à jour les tests `governor_test` sur `Site.road_cells` et ajouter
  `access_road_test.gd` (chemin contigu relié au Centre, trajet raccourci,
  toutes les routes du gouverneur reliées après une partie).

## Temps 4 — Vérification du plan corrigé

- Relecture : aucune règle TS ni oracle modifié, un seul `find` calcule la
  carte par type de poste, chemins déterministes, fonctions courtes, fichier
  sous 300 lignes. Tests de départ relancés : 170 verts.

## Temps 5 — Exécution

- Pas 1 : `SiteFinder` — `RoadMap` (accès, routes existantes, composante
  reliée, bâtiments, profondeur, parent), BFS depuis le carré du Centre,
  `_road_path` et validation `Placement.validate_roads` ; `Site.road_cells`
  remplace `road_cell`.
- Pas 2 : `Governor` — `_place` pose toutes les cases du chemin en un
  `Commands.place_roads`, résultat `{..., roads}` ; score inchangé.
- Pas 3 : tests — `governor_test` mis à jour sur `road_cells`,
  `access_road_test.gd` (2 tests : chemin contigu relié et trajet raccourci ;
  routes du gouverneur reliées et carrière atteinte), `run.gd`.
- Première vérification : **166 passés, 6 échecs**. Cause : les 4 voisines
  orthogonales du Centre sont très vite occupées par les premiers bâtiments du
  gouverneur (dépôt, hutte, source, maison), donc aucune route neuve ne
  pouvait partir. Retour au temps 3 : graines du BFS sur les cases voisines du
  carré d'accès 3×3 du Centre, et `ConstructionTravel._road_depths` aligné sur
  ce même carré. Re-vérification : **172 passés, 0 échec**, code 0, aucune
  erreur de script ; `--import` 0 ; `pnpm run oracle:godot` → 21 fichiers,
  aucun diff ; `npx eslint tools/godot` → 0 ; structure verte
  (`site_finder` 286, `governor` 70, `construction_travel` 77,
  `access_road_test` 105, `governor_test` 269 ; fonctions ≤ 60 lignes).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 `Governor._place` ne pose que la première case du chemin → 166 passés,
    6 échecs (camp, guérisseur, nourriture, routes) ;
  - M2 `_open_road_cell` refuse toute route neuve → 163 passés, 9 échecs
    (carrière et camp introuvables, village bloqué) ;
  - M3 `_trace_path` ne remet plus le chemin dans l'ordre → 171 passés,
    1 échec (2 vérifications de départ/arrivée) ;
  - M4 `ConstructionTravel._road_depths` revient aux 4 voisines orthogonales
    du Centre → 171 passés, 1 échec (trajet 12 < 12).
- Re-vérifié après restauration : **172 passés, 0 échec**, oracles sans diff,
  eslint 0.
- Sondes longues (tests existants) : 400 ticks village sain, 900 ticks
  (8 habitants, jamais sans nourriture), nouveau test 160 ticks (routes non
  vides, toutes reliées, carrière reliée), tous verts.
- Pas de capture : aucun changement d'interface (le rendu des routes existe
  déjà).
- Limites dites : la règle TS accepte toujours une route isolée pour la
  dotation (le joueur peut en poser une, parité oracle) ; le gouverneur ne
  relie pas une route isolée déjà posée, il la traite comme un obstacle ; le
  coût éventuel d'une route hors âge 1 est refusé par
  `Placement.validate_roads` ; pas de sauvegarde.
- Note du plan : 9/10 puis 10/10 après corrections ; note du résultat :
  **10/10** (élégance 2, propreté 2, cohérence 2, logique 2, structure 2).

## Vérifié

- Tests Godot : **172 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff. `npx eslint tools/godot` : 0.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Structure verte, aucune erreur de script, aucun changement d'interface.

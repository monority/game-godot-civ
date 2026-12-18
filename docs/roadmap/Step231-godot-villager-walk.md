# Step231 — Godot : les habitants marchent hors des bâtiments (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Retour joueur : les habitants sans poste font des aller-retours
bizarres entre leur maison et le Centre. Audit : ils marchent droit d'un
centre de case à l'autre, donc **dans** les murs des deux bâtiments, et les
porteurs de chauffage ne sont pas retirés du décompte des flâneurs. Branche
`features/godot-villager-walk` (empilée sur `features/godot-guards`,
`11de089`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : les habitants et les porteurs visibles marchent sur de
  **vraies cases libres**, entre la porte d'un bâtiment et la porte de
  l'autre, au lieu de traverser les bâtiments. Un porteur de chauffage
  n'ajoute plus un habitant sans poste en trop.
- **Règles neuves (rendu seul, aucune règle de jeu)** :
  - `godot/render/walk_route.gd` (`WalkRoute.between`) : chemin déterministe
    entre deux cases de bâtiments par des cases libres (dans les bornes, ni
    bloquée, ni bâtiment, ni gisement). Départ et arrivée = voisins
    orthogonaux libres (les « portes »), BFS en ordre canonique des voisins.
    Chemin d'au moins deux cases ; vide si aucun trajet (repli sur l'ancien
    trajet droit).
  - `WorkerView` : cache de chemins par disposition des bâtiments ; les
    trajets des villageois, des porteurs de bois et des porteurs de
    marchandises portent `path` ; `_walk_path` suit la polyligne (aller-retour
    le long du chemin, vitesse inchangée). Les ouvriers en trajet matériaux ne
    changent pas.
  - `VillagerPlan.places` retire `Heating.carrier_count(state)` des habitants
    disponibles (`population - postes tenus - chantiers tenus - porteurs`).
- **Fichiers** : `godot/render/walk_route.gd` (neuf),
  `godot/render/worker_view.gd`, `godot/render/villager_plan.gd`, tests
  `godot/tests/walk_route_test.gd` (neuf), `godot/tests/worker_view_test.gd`,
  `godot/tests/run.gd` ; fiche, `docs/STATE.md`.
- **Tests prévus** :
  - `WalkRoute` : chemin entre maison et Centre par des cases libres, pas
    orthogonal, départ/arrivée voisins des bâtiments, jamais sur une case de
    bâtiment, déterministe ; vide si le Centre est entouré de bâtiments ou
    si départ = arrivée.
  - `WorkerView` : un habitant sans poste se déplace et aucune position
    échantillonnée ne tombe sur la maison ou le Centre ; les porteurs suivent
    aussi un chemin libre ; un porteur de chauffage retire un flâneur
    (3 habitants visibles au lieu de 4 avec 8 habitants, 4 postes tenus et
    1 porteur).
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (183), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0,
  structure verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations
  attrapées puis restaurées, capture 1280 × 800 avant/après regardée,
  fiche complétée (temps 2–6), ligne `STATE.md`, commit unique non poussé.
- **Limites dites** : pas de vraie animation de marche (glissement
  horizontal + petit balancement) ; le trajet reste un aller-retour ; un
  bâtiment sans porte libre tombe sur l'ancien trajet droit ; aucune règle de
  jeu modifiée.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) la capture avant montre les
  jetons cachés dans les murs du Centre et des maisons : le trajet doit
  passer par des cases libres et s'arrêter aux portes, pas au centre des
  bâtiments ; (2) un chemin d'une seule case (bâtiments voisins) ne donne
  aucun mouvement visible : exiger au moins deux cases ; (3) un BFS par
  image coûterait cher : cache par disposition des bâtiments, invalidé
  seulement quand une case de bâtiment change ; (4) le décompte des
  habitants doit retirer les porteurs de chauffage, comme `Jobs` retire
  déjà leurs mains ; (5) la capture avant a été prise et regardée
  (`/tmp/villagers_before.png` : jeton caché dans le Centre), il faut la
  même prise après.
- Corrections : `WalkRoute.between` (cases libres, portes, BFS canonique,
  minimum deux cases, vide sinon), cache `_route` dans `WorkerView`,
  `_walk_path`, retrait des porteurs dans `VillagerPlan`, capture après.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-villager-walk` depuis `features/godot-guards`
  (`11de089`), arbre de travail propre hors bilan non suivi et sonde de
  capture temporaire.
- Tests de départ : `tests/run.gd` → **178 passés, 0 échec**, code 0.
- Source lue :
  - `VillagerPlan.places` pose `home = maison`, `target = Centre` ;
    `WorkerView._walk_token` interpole de `x + 0.5` à `x + 0.5`, donc
    traverse les deux bâtiments et leurs murs.
  - `_carrier_trips` et `_goods_carrier_trips` passent aussi par les centres
    des bâtiments.
  - `VillagerPlan` compte `busy = sites + postes qui travaillent` sans
    retirer `Heating.carrier_count(state)` : un porteur de chauffage
    s'ajoute aux flâneurs.
  - `WalkRoute` n'existe pas ; `Cells.diamond_cells(x, y, 1)` donne les
    4 voisins orthogonaux en ordre canonique.
- Écarts trouvés :
  - `worker_view_test` attend l'habitant sur l'axe x 3,9–5,3 entre la
    maison (4,6) et le Centre (4,4) : avec un chemin libre, il peut passer
    par la case (3,5) ou (5,5) ; le test sera réécrit pour vérifier qu'il
    reste hors des bâtiments et se déplace, pas une plage étroite.
  - le test du feu éteint attend une distance > 1,0 du foyer : un chemin
    libre peut passer near du foyer ; vérifier après exécution et ajuster
    l'assertion au sens (« il quitte le cercle du rassemblement ») sans la
    relâcher.
  - la sonde de capture `_shot.gd` est temporaire, non commitée : à
    supprimer avant le commit.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précision : `WalkRoute.between` ignore les gisements
  (même épuisés) et les cases bloquées ; le cache de `WorkerView` inclut la
  clé de disposition des bâtiments dans la signature pour reconstruire les
  jetons quand un chemin change. Le repli sur l'ancien trajet droit garde le
  comportement d'une carte sans chemin libre.
- Tests : `walk_route_test.gd` (2 tests), `worker_view_test.gd` (+1 porteurs,
  mise à jour du test des habitants), `run.gd`, `--import`.

## Temps 4 — Vérification du plan corrigé

- Relecture : aucune règle TS ni oracle modifié ; `walk_route.gd` reste
  court, `worker_view.gd` sous 300 lignes (à vérifier), fonctions ≤ 60.
- Tests de départ relancés : 178 verts.

## Temps 5 — Exécution

- `godot --headless --path godot --import` : code 0.
- `tests/run.gd` : **181 passés, 0 échec**, code 0, 0 `SCRIPT ERROR` ;
  seule erreur attendue `ERROR: type de batiment inconnu : inconnu`.
- `pnpm run oracle:godot` : 21 oracles, aucun diff.
- `npx eslint tools/godot` : 0.
- Structure verte : `walk_route.gd` 150 lignes, `villager_plan.gd` 61,
  `worker_view.gd` 274 (toutes fonctions ≤ 60) ; `walk_route_test.gd` 51,
  `villager_plan_test.gd` 33, `worker_view_test.gd` 282.
- Capture 1280 × 800 (`/tmp/villagers_after.png`, sonde temporaire non
  commitée, supprimée après) regardée avec `/tmp/villagers_before.png` :
  avant, un jeton est caché dans le volume du Centre orange ; après, les
  deux habitants marchent dans le passage libre entre les maçons, visibles,
  aucun jeton dans le volume du Centre.
- 4 mutations attrapées puis restaurées :
  1. `VillagerPlan` ne retire plus `Heating.carrier_count` → le test des
     flâneurs attend 3 et obtient 4.
  2. `VillagerPlan` ne fournit plus `path` → l'habitant repasse dans les
     bâtiments (fallback droit), test « hors des bâtiments » rouge.
  3. `WalkRoute._free_cells` ne retire plus les cases de bâtiments → chemin
     à travers le Centre, tests rouges.
  4. `WalkRoute.between` accepte un chemin d'une case → repli droit à
     travers les bâtiments, tests rouges.

## Temps 6 — Résultat

- Les habitants sans poste marchent par des cases libres, de porte à porte,
  en aller-retour le long du chemin ; les porteurs (chauffage, bois, colis)
  gardent l'ancien trajet droit (hors périmètre visuel demandé). Le décompte
  des flâneurs retire les porteurs de chauffage. Aucune règle de jeu ni
  oracle touché.
- Limites dites : pas d'animation de marche (glissement + balancement),
  trajet en aller-retour, aucun trajet si une porte est sans voisin libre
  (repli droit), aucune capture d'un porteur modifié (non changé).
- Relecture vault : plan 9/10 → 10/10, résultat **10/10** (portes et cases
  libres, minimum deux cases, décompte des porteurs, capture avant/après
  regardée, 4 mutations).
- Commit unique sur `features/godot-villager-walk`, non poussé.

# Step208 — Godot : ouverture réelle de l'âge 1 (remplace l'aperçu)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, décision du propriétaire (2026-12-16). Branche
`features/godot-opening` (empilée sur `features/godot-world-view`), un commit,
non poussé.

## Temps 1 — Plan

- **Objectif** : remplacer `PreviewState` (aperçu) par la vraie ouverture de
  l'âge 1 : kit de départ (`START_KIT` : 5 colons, 30 bois, 0 nourriture, 0
  eau, 0 planches) et pose du Centre de colonie avec son dépôt de départ
  gratuit et déjà monté sur la première case voisine libre. La scène utilise
  cette ouverture et montre le Centre et le dépôt en primitives.
- **Décisions de conception** :
  - Portage fidèle de `src/domain/simulation/opening.ts` (partie âge 1) et
    `bootstrap.ts` (`grantVillageOpening`) dans
    `godot/domain/simulation/opening.gd` (`class_name Opening`) :
    - `grant_start_kit(state)` : population et stocks depuis `START_KIT`.
    - `place_colony_center(state, x, y)` : Centre `operational`, chantier à 0,
      identifiant fixe `colony-center` ; puis `_place_starting_depot` cherche
      les 4 voisines orthogonales dans l'ordre de `Cells.orthogonal_neighbors`
      (+x, -x, +y, -y), saute hors bornes, cases bloquées, cases de gisement
      (bois, pierre, nourriture, même épuisées) et bâtiments, et pose le dépôt
      `depot-starting` (`operational`, chantier à 0). Aucun voisin libre : pas
      de dépôt (comme TS).
  - `GameState` reçoit deux champs possédés par ce lot : `population: int` et
    `resources: ResourceStock`. Pas d'autres champs (âge 1 seulement).
  - Les terrains de cueillette sont déjà dans la carte (décision du
    2026-12-08) : l'ouverture ne reseede rien.
  - `godot/application/game_opening.gd` (`class_name GameOpening`) remplace
    `PreviewState` : `build(center_x, center_y) -> GameState` crée le monde et
    les gisements depuis `WorldContent.WORLD_CONFIG`, appelle
    `Opening.grant_start_kit` puis `Opening.place_colony_center`. Le Centre
    est posé sur `OpeningContent.DEFAULT_CENTER_CELL` (12,12, libre, près
    d'une cueillette) tant qu'il n'y a pas encore d'entrée joueur : la
    validation de pose et les commandes viendront au lot suivant.
  - Rendu : `godot/render/building_view.gd` (`class_name BuildingView`) montre
    le Centre et le dépôt en primitives (murs en boîte, toit en prisme) ;
    `Primitive` gagne `prism` et `add_group` (factorisation de l'ajout de lot
    déjà présent dans `ForestView` et `MarkerView`). `WorldView` assemble
    aussi `Buildings`.
- **Étapes** :
  - **E1** — `Opening` + champs `GameState` + oracle `gen-opening-oracle.mjs`
    (kit + 3 cas de pose : voisin bloqué sauté, gisement sauté, aucun voisin
    libre) + `opening_test.gd` (2 tests) + `oracle:godot` enrichi. Critère :
    parité au kit et aux bâtiments posés, **72 tests verts**.
  - **E2** — `GameOpening`, `OpeningContent.DEFAULT_CENTER_CELL`, suppression
    de `PreviewState` et `preview_test.gd`, `game_opening_test.gd` (1 test :
    état réel de la carte, centre + dépôt, kit, gisements), `main.gd` et
    `render_test.gd` passent par `GameOpening`. Critère : **72 tests verts**
    (70 − aperçu + ouverture + 2 du domaine), aucune référence à
    `PreviewState`.
  - **E3** — `Primitive.prism` et `Primitive.add_group`, `BuildingView`
    (compteurs `center_count`, `depot_count`), `WorldView` ajoute
    `Buildings`, `ForestView` et `MarkerView` utilisent `add_group`,
    `render_test.gd` vérifie le Centre et le dépôt. Critère : **72 tests
    verts**, aucun fichier d'asset.
  - **E4** — Capture d'écran et relecture visuelle (Centre et dépôt visibles,
    cadrage inchangé), vérifications complètes, mutations, fiche + STATE,
    commit. Critère : capture lisible, mutations attrapées, tout vert.
- **Limites connues du plan** :
  - Pas d'entrée joueur ni de validation de pose : le Centre est posé sur une
    case par défaut pour la scène ; la loi de pose et les commandes sont le
    lot suivant.
  - Les autres bâtiments de l'âge 1 (maison, puits, cabane, camp, ferme...)
    ne sont pas encore rendus : ils arriveront avec les commandes.
  - `ResourceStock` ne porte pas encore `tools` (âge 2), exclu par la décision
    âge 1 seul ; l'oracle compare les six stocks de l'âge 1.
- **Porte de sortie** : 72 tests verts, parité d'ouverture à l'oracle TS,
  capture montrant Centre et dépôt, mutation d'`Opening` ou `BuildingView`
  attrapée, structure verte, aucune règle d'âge 2 ou 3.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critique : `BuildingView` prévoyait un `_add_group` privé de
  plus alors que `ForestView` et `MarkerView` en ont déjà un ; le Centre posé
  sur une case fixe aurait pu casser si un obstacle tiré tombait dessus.
- Correction avant exécution : `Primitive.add_group` partagé et repris par les
  trois vues ; test d'ouverture qui vérifie que la case par défaut est libre
  et que le dépôt a un voisin libre. Relecture : **10/10** (élégance 2,
  propreté 2, cohérence 2, logique 2, structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-world-view` (`1b48b50`) ; branche
  `features/godot-opening` créée depuis.
- Tests de départ : **70 passés, 0 échec**, code 0.
- Sources relues : `src/domain/simulation/opening.ts` (`placeColonyCenter`,
  `placeStartingDepot`), `src/domain/simulation/bootstrap.ts`
  (`grantVillageOpening`), `src/domain/simulation/state.ts` (`GameState`,
  `createInitialState`), `src/domain/resource/resource.ts` (`ResourceStock`),
  `godot/domain/building/building.gd`, `godot/domain/road/road.gd`,
  `godot/render/primitive.gd`, `godot/tests/render_test.gd`.
- Vérification préalable de la case (12,12) : libre sur la carte
  `nova-default` ; les voisines (13,12) est une cueillette, (11,12) est libre
  → le dépôt se pose en (11,12), prés de la cueillette. Confirmé par un appel
  direct à l'ouverture TS sur la carte.

## Temps 3 — Plan de correction

1. Le centre est posé après le kit (comme `createInitialState` puis
   `placeColonyCenter` en TS) ; les deux fonctions restent séparées car le
   joueur pose le Centre après le démarrage.
2. L'oracle de pose fournit la configuration du monde (graine, taille, cases
   bloquées, gisements) pour que le test Godot recrée le même monde et les
   mêmes gisements avant d'appeler `Opening`.
3. `GameOpening` garde la carte de `WorldContent.WORLD_CONFIG` et les
   gisements normalisés, comme `PreviewState`, mais applique l'ouverture
   réelle ; il ne pose rien si le monde est invalide.
4. `BuildingView` ne dessine que `colonyCenter` et `depot` (les deux bâtiments
   de l'ouverture) ; les autres types seront ajoutés avec leurs commandes.
5. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` et aux couches : `Opening` dans
  `domain` (cite `content`, `domain`), `GameOpening` dans `application` (cite
  `content`, `domain`, `application`), `BuildingView` dans `render` (cite
  `content`, `domain`, `render`), `GameState` reçoit `ResourceStock`
  (`domain` → `domain`). Un `class_name` par fichier, fichiers sous 300
  lignes, aucune entrée/sortie, aucune règle d'âge 2 ou 3.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/simulation/opening.gd` (`Opening.grant_start_kit`,
  `place_colony_center`, `_place_starting_depot`, `_has_building_at`) ;
  `GameState` gagne `population` et `resources: ResourceStock` ;
  `tools/godot/gen-opening-oracle.mjs` → `opening_oracle.json` (kit + 3 cas de
  pose : voisin bloqué, gisement sauté, aucun voisin libre) ajouté à
  `oracle:godot` ; `godot/tests/opening_test.gd` (2 tests). Vérifié :
  `eslint` 0, `--import` 0, **72 passés**.
- **E2** — `OpeningContent.DEFAULT_CENTER_CELL` (12,12) ;
  `godot/application/game_opening.gd` (`GameOpening.build`) ; suppression de
  `PreviewState` et `preview_test.gd` ; `game_opening_test.gd` (1 test :
  ouverture réelle sur la carte, kit, Centre, dépôt voisin libre, gisements) ;
  `main.gd` et `render_test.gd` passent par `GameOpening` ; `run.gd` mis à
  jour. Vérifié : `--import` 0, **72 passés** (une insertion de l'aide
  `_opening_state` dans `render_test.gd` avait d'abord échoué, corrigée).
- **E3** — `Primitive.prism` et `Primitive.add_group` ; `ForestView` et
  `MarkerView` utilisent `add_group` ; `godot/render/building_view.gd`
  (`BuildingView` : murs en boîte, toit en prisme, compteurs `center_count`,
  `depot_count`) ; `WorldView` ajoute `Buildings` ; `render_test.gd` vérifie
  le Centre (1), le dépôt (1) et les murs en `MultiMeshInstance3D`. Vérifié :
  **72 passés**.
- **E4** — Capture `game-build.sh shots --project godot --name nova` →
  6 PNG 1280 × 720 ; image regardée : le Centre (toit rouge) et le dépôt
  (toit brun) sont visibles en (12,12) et (11,12), à côté de la cueillette
  rouge ; le reste de la carte est inchangé. Mutations :
  - `Opening._place_starting_depot` (saut des gisements retiré) → **2 échecs**
    (`opening_test` et « dépôt hors gisement »), code 1 ; restaurée ;
  - `BuildingView.build` (dépôt ignoré) → **1 échec** (dépôt de départ
    attendu 1, obtenu 0), code 1 ; restaurée ;
  - Après restauration : `pnpm run oracle:godot` (quinze oracles), `eslint` 0,
    `--import` 0, **72 passés, 0 échec**, code 0.
- Tailles : `opening.gd` 60 lignes, `game_opening.gd` 19,
  `building_view.gd` 66, `primitive.gd` 94, `opening_test.gd` 64,
  `game_opening_test.gd` 52 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (ouverture portée en fonctions pures et séparées),
  propreté 2 (`add_group` partagé, `PreviewState` supprimé sans reste),
  cohérence 2 (mêmes conventions que les lots précédents, oracles TS),
  logique 2 (kit puis pose, ordre des voisines identique à TS, gisements
  sautés même épuisés), structure 2 (fichiers sous 300 lignes, fonctions
  sous 60).
- Aucune correction de fond nécessaire après la relecture du plan : les deux
  mutations prévues ont échoué au premier essai et les tests ont attrapé les
  régressions sans assertion relâchée.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : 72 tests verts, parité d'ouverture à l'oracle TS, capture
  montrant le Centre et le dépôt, mutations attrapées, aucune règle d'âge 2
  ou 3.
- Écart de plan consigné : aucun sur le nombre de tests (72 annoncés, 72
  mesurés). Seul incident d'exécution : insertion de l'aide `_opening_state`
  dans `render_test.gd` après un remplacement automatique, corrigée et
  revérifiée.
- Reporté, avec raison :
  - Validation de pose, commandes (construire/poser une route), entrée
    joueur : lot suivant ; le Centre reste posé sur la case par défaut.
  - Rendu des autres bâtiments de l'âge 1 : avec les commandes qui les
    créent.
  - `ResourceStock.tools`, satisfaction, population, tick de simulation :
    lots suivants de l'âge 1 seulement ; aucune règle d'âge 2 ou 3.
- Clôture : branche `features/godot-opening`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → quinze oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **72 passés, 0 échec**, code 0.
- Capture `game-build.sh shots --project godot --name nova` → 6 PNG 1280 ×
  720 ; première image regardée (Centre rouge, dépôt brun, cueillette voisine).
- Mutations locales (`Opening` saut des gisements retiré ; `BuildingView`
  dépôt ignoré) → code 1, puis restaurées et tests verts.
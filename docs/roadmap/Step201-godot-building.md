# Step201 — Godot : lot `domain/building` complet

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Un lot = une branche
(`features/godot-building`, empilée sur `features/godot-clean`) = un commit.

## Temps 1 — Plan

- **Objectif** : porter le reste de `src/domain/building/building.ts` dans
  `godot/domain/building/building.gd` : champs complets, constantes, création
  et filtres.
- **Règles portées** :
  - constantes `COLONY_CENTER_ID` (`colony-center`) et `STARTING_DEPOT_ID`
    (`depot-starting`) ;
  - champs `id`, `type`, `x`, `y`, `status`, `construction_ticks_left`,
    `staffed`, `active`, `level`, `wood` (le `level` de départ lit
    `ResidenceContent.STARTING_LEVEL`) ;
  - `create_building(id, type, x, y)` : un chantier prend
    `construction_ticks + 1` (le tick de portage, `MATERIAL_DELIVERY_TICKS`)
    et naît `underConstruction` ; un type sans chantier naît `operational` ;
  - `is_working()` : opérationnel, actif et doté ;
  - `is_food_post(type)` : ferme, hutte de cueillette, camp de chasseurs ;
  - `count_active_of_type(buildings, type, where)` : le filtre optionnel
    `where` (une fonction) est porté cette fois.
- **Fichiers** :
  - `godot/domain/building/building.gd` (réécrit) ;
  - `tools/godot/gen-building-oracle.mjs` (neuf) + `package.json`
    (`oracle:godot`) ;
  - `godot/tests/fixtures/building_oracle.json` (généré) ;
  - `godot/tests/building_test.gd` (neuf) + `godot/tests/run.gd` (inscription).
- **Oracle** : constantes, création des 13 types du catalogue, `isWorking`
  sur les 8 combinaisons (`status` × `active` × `staffed`), `isFoodPost` sur
  les 13 types, `countActiveOfType` sur un jeu de bâtiments avec les filtres
  `none`, `staffed` et `active`.
- **Tests** : 6 tests dans `building_test.gd` (constantes, création, working,
  food post, comptage, type inconnu refusé).
- **Commande** : `pnpm run oracle:godot`,
  `npx eslint tools/godot`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : oracle `building` écrit, 36 tests verts (30 + 6),
  aucun test existant modifié, mutation de `_MATERIAL_DELIVERY_TICKS` (1 → 2)
  attrapée (échecs, code 1), test de structure vert.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-clean` (`a74fdcd`) ; branche
  `features/godot-building` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **30 passés, 0 échec**, code 0.
- Source TS relue : `src/domain/building/building.ts` — constantes lignes
  5–11, champs lignes 19–53, `isFoodPost` 66–68, `isWorking` 85–87,
  `countActiveOfType` 90–102, `createBuilding` 105–119. Tous les
  `constructionTicks` du catalogue valent 2.
- Le filtre `where` de `countActiveOfType` est utilisé par
  `src/domain/economy/economy.ts` ligne 109 (bâtiments reliés à une route) :
  il reste donc nécessaire.
- Écarts repérés :
  1. `createBuilding` lève une exception sur un type inconnu
     (`BUILDING_DEFINITIONS[type]` vaut `undefined`) ; en GDScript, un
     `push_error` + retour `null`.
  2. Le filtre `where` est un prédicat TS : en GDScript, un `Callable`
     optionnel, et l'oracle nomme ses filtres (`none`, `staffed`, `active`)
     pour que le test construise le même `Callable`.
  3. `level` lit `RESIDENCE_STARTING_LEVEL` → `ResidenceContent.STARTING_LEVEL`.

## Temps 3 — Plan de correction

1. `building.gd` : type inconnu → `push_error` + `return null`, dit comme
   limite (l'ancien code lève).
2. `gen-building-oracle.mjs` : cas de comptage avec champ `filter` nommé et
   `count_buildings` écrits dans l'oracle ; le test associe le nom au
   `Callable` correspondant.
3. `create_building` prend des noms de paramètres `building_id`,
   `building_type`, `cell_x`, `cell_y` pour ne pas masquer les champs.
4. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Plan conforme à `Step195-architecture-godot.md` : `building.gd` est dans
  `domain` et ne cite que `content` (`BuildingContent`, `ResidenceContent`) ;
  un `class_name` par fichier (`Building`), aucune entrée/sortie, aucun
  singleton, fonctions pures ; `gen-building-oracle.mjs` passe par
  `tools/godot/oracle.mjs`.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

1. `godot/domain/building/building.gd` réécrit : constantes `COLONY_CENTER_ID`,
   `STARTING_DEPOT_ID`, `_MATERIAL_DELIVERY_TICKS`, les dix champs, `is_active`,
   `is_working`, `is_food_post`, `count_active_of_type` avec le filtre `where`,
   `create_building`.
2. `tools/godot/gen-building-oracle.mjs` créé (passe par `oracle.mjs`) et
   ajouté à `oracle:godot` dans `package.json`.
3. `godot/tests/building_test.gd` créé (6 tests) et inscrit dans
   `godot/tests/run.gd`.
4. `pnpm run oracle:godot` → les six oracles écrits, dont
   `building_oracle.json` (constantes, 13 créations, 8 cas `is_working`,
   13 `is_food_post`, 5 bâtiments et 6 cas de comptage).
5. `npx eslint tools/godot` → 0.
6. `godot --headless --path godot --import` → code 0 (`Building` enregistré).
7. `godot --headless --path godot --script res://tests/run.gd` →
   **36 passés, 0 échec**, code 0.
8. Mutation `_MATERIAL_DELIVERY_TICKS` 1 → 2 → **35 passés, 1 échec**, code 1
   (`test_create_building_matches_oracle`) ; restauré, tests verts.
9. Tailles : `building.gd` 97 lignes, `building_test.gd` 84,
   `gen-building-oracle.mjs` 89 ; fonctions sous 60 lignes.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - `create_building` rend `null` + `push_error` sur un type inconnu (l'ancien
    code lève) ; l'erreur s'affiche aussi dans la sortie du test, sans échec.
  - `is_resting_for_tools` et le repos faute d'outil ne sont pas portés (lot
    outils).
  - Les règles qui lisent les nouveaux champs (`level`, `wood`, `staffed`)
    viendront avec leurs lots (économie, production, population).
- Clôture : branche `features/godot-building`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les six oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **36 passés, 0 échec**, code 0.
- Mutation locale (`_MATERIAL_DELIVERY_TICKS` 1 → 2) → **35 passés, 1 échec**,
  code 1, puis restaurée et tests verts.
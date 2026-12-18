# Step199 — Godot : lot `domain/storage` (plafonds et écrêtage)

Quatrième passage de la pipeline (`docs/godot/PIPELINE.md`) : `src/domain/storage/storage.ts`
et les deux aides de `src/domain/building/building.ts` qu'il demande
(`isActive`, `countActiveOfType`). Un lot = une branche (`features/godot-storage`)
= un commit.

## Temps 1 — Plan

- **Objectif** : porter les plafonds de stockage (nourriture, eau, matériaux) et
  `clampStorage` vers `godot/domain/`, avec un oracle TypeScript → JSON.
- **Décision sur l'état** : pas encore de classe d'état en GDScript. Les
  fonctions prennent un `state: Dictionary` aux clés snake_case (`rules`,
  `buildings`, `resources`), les mêmes que `Rules.resolve()` et que la future
  sauvegarde. Un bâtiment est un dictionnaire (`type`, `status`, `active` au
  minimum). Seul l'état lu est demandé ; les autres champs viendront avec leurs
  lots.
- **Fichiers** :
  - `godot/domain/building/building.gd` (`Building`) : premier fichier du
    dossier. `is_active(building)`, `count_active_of_type(buildings, type)`.
    Le filtre `where` optionnel de l'ancien code n'est pas porté tant que
    personne ne l'appelle.
  - `godot/domain/storage/storage.gd` (`Storage`) : `food_capacity`,
    `water_capacity`, `material_capacity`, `clamp_storage(state)` qui rend le
    dictionnaire des pertes (`food_wasted`, `water_wasted`, `wood_wasted`,
    `stone_wasted`, `planks_wasted`) et écrit les stocks écrêtés.
- **Règles portées** : entrepôt opérationnel et actif → +600 nourriture,
  +400 eau ; dépôt actif → +150 matériaux ; grand dépôt actif → +450 ;
  un bâtiment en construction ou au repos ne compte pas ; le plafond des
  matériaux est le même pour bois, pierre et planches ; les pertes sont le
  dépassement strict, jamais négatif.
- **Oracle** : `tools/godot/gen-storage-oracle.mjs` (Vite SSR) écrit
  `godot/tests/fixtures/storage_oracle.json` : six cas (colonie vide avec
  débordement des cinq stocks, entrepôt actif, entrepôt en construction et
  entrepôt au repos, dépôt actif, deux dépôts + grand dépôt actif, grand dépôt
  au repos, type inconnu `house` ignoré). Chaque cas donne les bâtiments, les
  stocks de départ, les capacités attendues, les pertes et les stocks après
  écrêtage. L'ancien code est appelé sur des objets partiels : il ne lit que
  `rules.storage`, `buildings` et `resources`.
- **Tests** : `godot/tests/storage_test.gd`, inscrit dans `tests/run.gd` :
  1. capacités et pertes égales à l'oracle pour chaque cas ;
  2. stocks après écrêtage égaux à l'oracle ;
  3. la loi suit ses règles : `rules.storage.food_base_capacity = 100`, 500
     nourritures → 400 perdues, stock 100 ;
  4. écrêter deux fois ne perd plus rien.
- **Commande** : `node tools/godot/gen-storage-oracle.mjs`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : les 26 tests existants restent verts, les 4 nouveaux
  passent, le test de structure reste vert (≤ 300 lignes, ≤ 60 lignes par
  fonction, aucun import ascendant).

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-rules` (`ede88dd`) ; branche
  `features/godot-storage` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **26 passés, 0 échec**, code 0.
- Source TS relue : `storage.ts` (133 lignes) importe `countActiveOfType`
  (`building.ts`) ; `isActive` = `status === "operational" && active`.
  `clampStorage` lit `state.rules.storage`, `state.buildings`,
  `state.resources` et écrit les cinq stocks.
- Écarts repérés :
  1. `storage.ts` importe `GameState` et `building.ts` ; pas encore d'état ni
     de module bâtiment en GDScript → décision « état en `Dictionary` » et
     premier fichier `domain/building/building.gd`.
  2. `countActiveOfType` a un filtre `where` optionnel ; aucun appelant ici →
     non porté, dit dans la fiche.
  3. Les noms de pertes passent en snake_case (`foodWasted` → `food_wasted`),
     comme le reste du portage.

## Temps 3 — Plan de correction

1. État en `Dictionary` snake_case : documenté dans `storage.gd` et la fiche ;
   les fonctions lisent `state["rules"]["storage"]`, `state["buildings"]`,
   `state["resources"]`.
2. `Building` : `is_active` et `count_active_of_type(buildings, type)` sans
   `where` ; oracle et tests n'utilisent que ces deux fonctions.
3. Oracle : valeurs normalisées en snake_case (y compris les clés de pertes) ;
   les règles ne sont pas recopiées dans l'oracle, le test utilise
   `Rules.resolve()` pour bâtir l'état. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Plan conforme à `Step195-architecture-godot.md` : fichiers sous
  `godot/domain/building/` et `godot/domain/storage/`, couches autorisées
  (`domain` cite `domain` et `content`), un `class_name` par fichier égal au
  nom du fichier, aucune IO, aucun singleton, fonctions pures (seul l'état
  passé est modifié par `clamp_storage`, comme en TS).
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

1. `building.gd`, `storage.gd`, `gen-storage-oracle.mjs`, `storage_test.gd`
   écrits ; `run.gd` et `package.json` (`oracle:godot`) mis à jour.
2. `node tools/godot/gen-storage-oracle.mjs` → `oracle ecrit : storage_oracle.json`
   (7 cas : `empty_overflow`, `warehouse_active`, `warehouse_wip_and_off`,
   `depot_active`, `two_depots_and_large_depot`, `large_depot_off`,
   `house_is_ignored`).
3. `npx eslint tools/godot/gen-storage-oracle.mjs` → 0.
4. `godot --headless --path godot --import` (nouveaux `class_name` :
   `Building`, `Storage`) → code 0.
5. `godot --headless --path godot --script res://tests/run.gd` →
   **30 passés, 0 échec**, code 0 (26 anciens + 4 `storage_test`).
6. Preuve que l'oracle attrape une dérive : `material_per_large_depot`
   450 → 449 dans `rules.gd` → 5 échecs, code 1 ; restauré, tests verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - État en `Dictionary` non typé tant que `domain/simulation` n'est pas porté ;
    les clés suivent déjà la convention snake_case.
  - `count_active_of_type` sans filtre `where` : aucun appelant.
  - `createBuilding`, `isWorking` et le reste de `building.ts` attendent leurs
    lots ; `is_active` et `count_active_of_type` sont les seuls morceaux portés.
- Clôture : branche `features/godot-storage`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `node tools/godot/gen-storage-oracle.mjs` → `oracle ecrit : storage_oracle.json`.
- `npx eslint tools/godot/gen-storage-oracle.mjs` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **30 passés, 0 échec**, code 0 (`storage_test` 4 tests).
- Mutation locale (`material_per_large_depot` 450 → 449) → code 1, puis
  restaurée et tests verts.

# Step204 — Godot : lot `domain/road` (routes et accès, âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Direction du
propriétaire (2026-12-16), citée : « Pour l'instant on se focus uniquement sur
l'age 1. On ne construit rien des ages suivant tant que les fondations ne sont
pas super solide. » Ce lot ne porte que la route et ses accès : aucune règle
d'âge 2 ou 3. Un lot = une branche (`features/godot-road`, empilée sur
`features/godot-water`) = un commit.

## Temps 1 — Plan

- **Objectif** : porter `src/domain/road/road.ts` et fermer `network.ts`
  (`isAdjacentToRoad`), limites signalées par `Step202` et `Step203`.
- **Règles portées** :
  - `Road` : `id`, `cells` (clés canoniques triées) ;
  - `Road.create(id, cells)` : copie et trie les cases (y puis x) ;
  - `Road.all_road_cells(roads)` : ensemble des cases de toutes les routes ;
  - `Road.access_cells(roads, centers)` : cases de route + la case de chaque
    centre et les 8 cases de son carré (le Centre de colonie est le premier
    nœud d'accès, `Step167-bis`) ;
  - `Network.is_adjacent_to_road(roads, x, y)` : forme ponctuelle de
    l'adjacence, rassemble les cases elle-même.
- **Décisions de conception** :
  - `centers` est `Array[Vector2i]` (une case Godot typée) ; l'ensemble de
    cases rendu est un `Dictionary` clé `"x,y"` → `true` (même convention que
    `Network` et `Economy`).
  - Aide partagée `roads_from(items)` dans `godot/tests/test_case.gd` pour
    construire les routes d'un cas d'oracle depuis `road_test.gd` et
    `network_test.gd` (pas de copie).
- **Étapes** (chacune avec son critère d'acceptation) :
  - **E1** — `godot/domain/road/road.gd` (`Road`), oracle
    `tools/godot/gen-road-oracle.mjs` → `road_oracle.json`, suite
    `godot/tests/road_test.gd`. Critère : tri de `create`, union
    `all_road_cells`, carré du Centre `access_cells` identiques à l'oracle.
  - **E2** — `Network.is_adjacent_to_road`, cas `road_cases` ajoutés à
    `gen-network-oracle.mjs` et test `test_adjacent_to_road_matches_oracle`
    dans `network_test.gd`. Critère : tous les cas verts, les cas existants
    inchangés.
  - **E3** — Vérification complète, mutation, fiche + STATE, commit. Critère :
    `pnpm run oracle:godot`, `npx eslint tools/godot`, `--import`,
    `tests/run.gd` verts, mutation attrapée, arbre propre après commit.
- **Limites connues du plan** :
  - Le coût des routes (5 argent par case) vit dans les commandes de pose
    (`commands.ts`) et suivra avec elles ; `road.ts` ne le porte pas.
  - `access_cells` attend `Array[Vector2i]` (les appelants passeront les
    positions du Centre) ; l'ancien code accepte un itérable quelconque.
- **Commande** : `pnpm run oracle:godot`, `npx eslint tools/godot`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : oracles `road` et `network` à jour, 54 tests verts
  (50 + 3 route + 1 réseau), aucun test existant relâché, mutation de
  `access_cells` (carré du Centre) attrapée, structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (propreté 1,5/2, structure 2, logique 2,
  élégance 1,5, cohérence 2). Critique : `road_test.gd` et `network_test.gd`
  auraient chacun recréé la construction des routes depuis l'oracle.
- Correction avant exécution : une seule aide `roads_from(items)` dans
  `test_case.gd`, utilisée par les deux suites. Relecture : **10/10**
  (élégance 2, propreté 2, cohérence 2, logique 2, structure 2). Exécution
  autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-water` (`9537989`) ; branche
  `features/godot-road` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **50 passés, 0 échec**, code 0.
- Source TS relue : `src/domain/road/road.ts` (50 lignes : `createRoad`,
  `allRoadCells`, `accessCells`, `compare`) et `network.ts`
  (`isAdjacentToRoad` ligne 32).
- Écarts repérés :
  1. `accessCells` prend un `Iterable<{x, y}>` → `Array[Vector2i]` en Godot.
  2. `createRoad` trie par `parseCellKey` (y puis x) → `Cells.sorted_cell_keys`
     déjà porté et vérifié (`cells_test.gd`).
  3. Aucun changement dans `Economy` : il reçoit déjà `road_cells`, que
     `Road.all_road_cells` fournit désormais.

## Temps 3 — Plan de correction

1. `Road.create` prend `cells_value: Array[String]` typé ; `access_cells`
   prend `centers: Array[Vector2i]` typé.
2. L'oracle `network` écrit un bloc `road_cases` séparé (les cas existants de
   `is_adjacent_to_cells` ne changent pas) ; le test réseau construit les
   routes par `roads_from`.
3. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `road.gd` et `network.gd` sont
  dans `domain` et ne citent que `domain` (`Cells`, `Road`) ; un `class_name`
  par fichier (`Road`, `Network`), aucune entrée/sortie, aucun singleton,
  fonctions pures ; pas de règle d'âge 2 ou 3.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/road/road.gd` (`Road` : `create`, `all_road_cells`,
  `access_cells`), `tools/godot/gen-road-oracle.mjs` → `road_oracle.json`
  (3 créations dont doublon et liste vide, union de deux routes, 4 cas d'accès
  dont deux centres qui se chevauchent), `godot/tests/road_test.gd` (3 tests),
  aide partagée `cell_set` et `roads_from` dans `godot/tests/test_case.gd`,
  inscrits dans `run.gd` et `oracle:godot`. Vérifié : oracle écrit, `--import`
  0, **53 passés**.
- **E2** — `Network.is_adjacent_to_road(roads, x, y)` ; `gen-network-oracle.mjs`
  écrit `road_cases` (5 cas : voisin, case de la route elle-même, diagonale,
  aucune route, deuxième route) ; `network_test.gd` utilise `cell_set` et
  gagne `test_adjacent_to_road_matches_oracle`. Vérifié :
  `pnpm run oracle:godot` → onze oracles écrits, `eslint` 0, `--import` 0,
  **54 passés, 0 échec**, code 0.
- **E3** — Vérification complète : mutation de `access_cells`
  (`range(-1, 2)` → `range(0, 2)` pour `dy`) → **3 échecs**, code 1 ;
  restaurée → **54 passés**, code 0.
- Tailles : `road.gd` 43 lignes, `road_test.gd` 43,
  `gen-road-oracle.mjs` 62, `test_case.gd` 72 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2, propreté 2 (aucune copie : `cell_set` et
  `roads_from` partagés), cohérence 2 (ensembles `"x,y" -> true`),
  logique 2 (`domain` ne cite que `domain`), structure 2.
- Aucun critère déjà validé ne baisse : les 50 tests d'avant restent verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - Le coût de pose des routes (5 argent par case) et l'extension d'une route
    au glisser vivent dans les commandes (`commands.ts`) → lot commandes.
  - Le reste de l'âge 1, dans l'ordre : saison, monde et gisements
    (`wood`, `stone`, `food`, troupeaux), production âge 1 (extraction bois et
    pierre, cueillette et gibier, puits et consommation), population et
    satisfaction, métiers et manœuvres, puis `simulation`.
  - Aucun contenu d'âge 2 ou 3 n'est ouvert avant que ces fondations soient
    vertes.
- Clôture : branche `features/godot-road`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les onze oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **54 passés, 0 échec**, code 0.
- Mutation locale (`access_cells`) → code 1, puis restaurée et tests verts.
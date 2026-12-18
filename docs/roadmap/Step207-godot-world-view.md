# Step207 — Godot : lot B rendu primitif du monde (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Décisions du
propriétaire (2026-12-16) : forêt totalement libre (arbres hors grille),
montagne autour des massifs, primitives GDScript seulement, deux lots séparés.
Un lot = une branche (`features/godot-world-view`, empilée sur
`features/godot-world`) = un commit.

## Temps 1 — Plan

- **Objectif** : rendre visible la nouvelle carte de l'âge 1 avec des
  primitives GDScript : sol, damier, massifs, obstacles, forêt libre, repères
  de gisements et jeton de gibier, sans aucun fichier d'asset externe.
- **Décisions de conception** :
  - `PreviewState` (`godot/application/preview_state.gd`) compose un
    `GameState` de présentation depuis `WorldContent.WORLD_CONFIG` (monde,
    gisements bois/pierre/nourriture) : la couche `render` ne fabrique pas
    l'état, elle reçoit un `GameState`.
  - Zones de forêt dans `WorldContent.WORLD_CONFIG["forests"]` : ellipses
    `{x, y, radius_x, radius_y, trees}` centrées sur les amas de bois. Les
    arbres sont placés **hors grille** (positions flottantes, tailles
    variées) par un tirage déterministe (`Rng(hash(seed|forest|zone))`) ; les
    cellules de bois restent invisibles.
  - Massifs : les cases de `blocked_cells` de la carte (35) deviennent des
    pics basse définition (cônes à 6 faces, hauteur variée par case) ; les
    autres cases bloquées (obstacles tirés) deviennent de petits rochers.
  - Repères : cueillette = petites sphères rouges, gibier = jeton ambre,
    pierre = petits rochers gris. Le bois n'a pas de repère (la forêt le
    montre).
  - `Primitive` (`godot/render/primitive.gd`) : fabrique matériaux, maillages
    et `MultiMeshInstance3D` (un seul nœud par famille : damier, arbres,
    pics, rochers, repères).
  - `WorldView` assemble `TerrainView`, `ForestView`, `MarkerView` ; `main.gd`
    appelle `PreviewState.build()` puis `WorldView.build(state)` et cadre la
    caméra sur le plateau.
- **Étapes** :
  - **E1** — zones `forests` dans `WORLD_CONFIG` ; `PreviewState.build()` ;
    `preview_test.gd` (test 1). Critère : état valide, 35 massifs, 8 bois,
    6 pierres, 16 cueillettes + 6 gibiers.
  - **E2** — `Primitive` + `TerrainView` (sol, damier, 35 pics de massif,
    rochers d'obstacles, compteurs exposés). Critère : compteurs et maillages
    attendus, aucun fichier externe.
  - **E3** — `ForestView` : `tree_spots(world, forests)` pur et déterministe
    (positions libres, hors cases bloquées, hors bornes exclues, positions
    flottantes hors grille) + construction en `MultiMesh`. Critère : deux
    appels donnent les mêmes positions, nombre d'arbres égal à la somme des
    zones, aucune position sur une case bloquée ni sur un centre de cellule.
  - **E4** — `MarkerView`, `WorldView`, `main.tscn`/`main.gd` (le cube de la
    phase 0 disparaît), `scene_test.gd` mis à jour, `render_test.gd` (2 tests)
    + `preview_test.gd` inscrit dans `run.gd`. Critère : la scène charge
    `Camera3D`, `Sun`, `WorldView` ; les vues créent Terrain, Forest, Markers
    avec les bons compteurs.
  - **E5** — Capture d'écran de la scène (`game-build.sh shots`), cadrage
    vérifié à l'œil, vérifications complètes, mutation, fiche + STATE,
    commit. Critère : capture lisible montrant la carte, les massifs, la
    forêt libre et les repères ; `pnpm run oracle:godot`, `npx eslint
    tools/godot`, `--import`, `tests/run.gd` verts ; mutation attrapée ; arbre
    propre après commit.
- **Limites connues du plan** :
  - Aucun fichier d'asset : formes et couleurs uniques, le graphisme fin
    viendra plus tard.
  - Les arbres évitent les cases bloquées (massifs et obstacles) ; rien
    n'empêche un arbre près d'un repère de gisement (décor seulement).
  - Le jeton de gibier est posé à la position du troupeau dans l'état ; le
    déplacement animé viendra avec la simulation.
- **Porte de sortie** : 69 tests verts (66 + 1 aperçu + 2 rendu), scène
  affichée sur capture, aucune règle d'âge 2 ou 3, mutation de `ForestView`
  ou `TerrainView` attrapée, structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (propreté 2, structure 2, logique 2, cohérence 1,5,
  élégance 1,5). Critique : les compteurs de vues n'étaient pas exposés, donc
  les tests auraient compté des nœuds à l'aveugle ; et la caméra n'était pas
  réglée par le code.
- Correction avant exécution : compteurs `mountain_count`, `obstacle_count`,
  `tree_count`, `forage_count`, `game_count`, `stone_count` exposés pour les
  tests ; cadrage caméra dans `main.gd` (`_frame_camera(world)`). Relecture :
  **10/10** (élégance 2, propreté 2, cohérence 2, logique 2, structure 2).
  Exécution autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-world` (`079fb43`) ; branche
  `features/godot-world-view` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **66 passés, 0 échec**, code 0.
- Scène actuelle relue : `godot/main.tscn` (caméra, soleil, cube orange),
  `godot/main.gd` (rotation du cube), `godot/tests/scene_test.gd`. Rendu TS
  relu pour les repères et le sol (`src/renderer/scene/terrain.ts`,
  `deposits.ts`).
- Écarts repérés :
  1. `main.tscn` ne porte encore qu'un cube → la scène principale devient
     `WorldView`, `scene_test.gd` change ses assertions (avec cause).
  2. La couche `render` ne peut pas citer `application` → `main.gd` (racine)
     compose `PreviewState` et le passe à `WorldView`.
  3. Les massifs doivent être distingués des obstacles tirés → `TerrainView`
     reçoit `WorldContent.WORLD_CONFIG["blocked_cells"]` comme cases de
     montagne ; le reste de `world.blocked_cells` devient rochers.
  4. `cell_set` est une aide de test (`test_case.gd`) → `TerrainView` fait son
     propre ensemble de clés local, sans dépendre des tests.

## Temps 3 — Plan de correction

1. `build()` sur `WorldView` reçoit `GameState` ; `main.gd` fait
   `world_view.build(PreviewState.build())` puis cadre la caméra.
2. `Primitive.multi(...)` prend un `Mesh`, une couleur et une liste de
   `Transform3D` ; chaque vue construit ses familles en `MultiMeshInstance3D`.
3. `ForestView.tree_spots` ne pose qu'une position par tirage dans l'ellipse,
   rejette hors bornes et cases bloquées (`floori` de la position), exposée
   statique pour le test.
4. `TerrainView` : compteurs exposés (`mountain_count`, `obstacle_count`) ;
   `MarkerView` : `forage_count`, `game_count`, `stone_count` ; `ForestView` :
   `tree_count`.
5. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `primitive.gd`,
  `terrain_view.gd`, `forest_view.gd`, `marker_view.gd`, `world_view.gd` dans
  `render` (citent `content`, `domain`, `render` uniquement) ;
  `preview_state.gd` dans `application` (cite `content`, `domain`) ;
  un `class_name` par fichier ; aucune entrée/sortie, aucun singleton ;
  aucune règle d'âge 2 ou 3.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `WorldContent.WORLD_CONFIG["forests"]` (4 ellipses : 16, 12, 10,
  12 arbres = 50) ; `godot/application/preview_state.gd` (`PreviewState.build`
  → `GameState` avec monde et gisements normalisés) ; `preview_test.gd`
  (1 test). Vérifié : `--import` 0, **67 passés**.
- **E2** — `godot/render/primitive.gd` (matériaux mats, boîte, cylindre,
  cône, sphère, lot `MultiMeshInstance3D`, pose) ; `godot/render/terrain_view.gd`
  (sol, damier 24 × 24, 35 pics de massif à 6 faces, rochers des obstacles
  tirés, compteurs `mountain_count`, `obstacle_count`) ; `render_test.gd`
  (test terrain). Vérifié : **68 passés**.
- **E3** — `godot/render/forest_view.gd` (`tree_spots` pur et déterministe
  hors grille, rejet des bords et des cases bloquées ; `build` en trois lots :
  troncs, feuillages sombres et clairs) ; `render_test.gd` gagne le test des
  positions (50 arbres, déterminisme, hors grille). Vérifié : **69 passés**.
- **E4** — `godot/render/marker_view.gd` (cueillettes rouges, jetons gibier
  ambre, pierres grises), `godot/render/world_view.gd` (assemble Terrain,
  Forest, Markers), `godot/main.gd` (`PreviewState.build`, `WorldView.build`,
  `_frame_camera`), `godot/main.tscn` (cube retiré, `WorldEnvironment`,
  `WorldView` ajouté), `scene_test.gd` mis à jour, `render_test.gd` gagne
  `test_world_view_builds_terrain_forest_and_markers`. Vérifié : **70 passés,
  0 échec**, code 0.
- **E5** — Capture : `game-build.sh shots --project godot --name nova` →
  6 PNG 1280 × 720 ; image regardée : la carte entière est cadrée, le damier
  est lisible, les trois massifs sont visibles, les quatre amas de forêt sont
  hors grille, les cueillettes (rouges), le jeton gibier (ambre), les pierres
  et les obstacles (rochers sombres) sont distincts. Mutations :
  - `TerrainView._build_obstacles` (`if mountains.has(...)` → `if false`) →
    **1 échec** (32 attendu, 67 obtenu), code 1 ; restaurée ;
  - `ForestView.tree_spots` (`wanted * ATTEMPT_FACTOR` → `wanted`) → **non
    attrapée** (aucun rejet dans les zones livrées) ; le test gagne une zone
    sur un massif (`16.5, 20.5`) qui exige 0 arbre, puis la mutation réelle de
    la règle (`if world.is_blocked(...)` → `if false`) → **1 échec** (0
    attendu, 5 obtenu), code 1 ; restaurée → **70 passés**, code 0.
- Tailles : `forest_view.gd` 80 lignes, `primitive.gd` 73, `terrain_view.gd`
  92, `marker_view.gd` 60, `world_view.gd` 26, `render_test.gd` 80 (après
  ajout) ; toutes les fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10 après correction** : élégance 2 (une vue par famille, `Primitive`
  seule fabrique), propreté 2 (aucun nœud par tuile, lots fusionnés), cohérence
  2 (couches respectées : `render` cite `content`/`domain`/`render`,
  `application` cite `content`/`domain`), logique 2 (positions libres
  déterministes, compteurs exposés), structure 2 (fichiers sous 300 lignes,
  fonctions sous 60).
- Le premier passage de mutation de la forêt ne prouvait pas la règle
  d'exclusion des massifs : cas « aucun arbre sur un massif » ajouté, mutation
  rejouée, aucun test antérieur retiré.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : scène visible sur capture, 70 tests verts, mutations
  attrapées, aucune règle d'âge 2 ou 3.
- Écart de plan consigné : porte annoncée à 69 tests ; mesuré **70**
  (`render_test.gd` a 3 tests : terrain, forêt, assemblage, en plus de
  l'aperçu). Aucune assertion retirée.
- Corrigé en route : mutation de la forêt non attrapée → zone témoin sur un
  massif.
- Reporté, avec raison :
  - Interface (barre de ressources, commandes) et humains/chantier → lots
    suivants de l'âge 1.
  - Troncs et feuillages partagent les positions tirées : une animation de
    croissance n'est pas au plan de ce lot.
  - Graphismes fins (matériaux, ombres douces, formes plus riches) : primitives
    seulement selon la décision du propriétaire.
- Clôture : branche `features/godot-world-view`, un commit, fiche + STATE mis
  à jour.

## Vérifié

- `pnpm run oracle:godot` non requis par ce lot (aucun oracle changé ; les
  oracles sont relus par les tests existants).
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **70 passés, 0 échec**, code 0.
- Capture `game-build.sh shots --project godot --name nova` → 6 PNG 1280 ×
  720 ; première image regardée (carte complète, massifs, forêt libre,
  repères).
- Mutations locales (`TerrainView` filtre des obstacles ; `ForestView`
  exclusion des cases bloquées) → code 1, puis restaurées et tests verts.

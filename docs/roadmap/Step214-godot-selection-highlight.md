# Step214 — Godot : surbrillance du bâtiment sélectionné

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, demande du propriétaire (2026-12-16) : « ok go avec pipeline »
(option 1 : surbrillance du bâtiment sélectionné). Branche
`features/godot-selection-highlight` (empilée sur `features/godot-info-panel`,
`656972a`), un commit, non poussé.

## Temps 1 — Plan

- **But** : quand un bâtiment est sélectionné, le décor montre où il est. Le
  panneau dit ce qu'il fait ; la carte montre sa case.
- **Rendu** : `godot/render/selection_view.gd` (`SelectionView extends Node3D`) :
  - un cadre ambre au sol autour de la case (4 barres plates, 0,16 d'épaisseur,
    à 0,04 au-dessus du sol) ;
  - un jeton ambre au-dessus du bâtiment (cône à 4 faces, pointe vers le bas,
    à 1,4 de haut, au-dessus du plus haut toit de l'âge 1 : 0,86) ;
  - un seul nœud `Marker` créé à la première sélection, déplacé ensuite ;
    `show_cell(cell)`, `clear()`, `visible_cell`, `is_shown()` pour les tests ;
  - aucun état de simulation lu ni modifié, aucune animation.
- **Sélection** : `Inspector.cell_of(state, building_id)` rend la case du
  bâtiment ou `Inspector.NO_CELL` (`(-1, -1)`). `main.gd` :
  - nœud `SelectionView` dans `main.tscn` (frère de `PreviewView`) ;
  - `_select_building(id)` déplace ou efface le repère puis rafraîchit le
    panneau ; le clic gauche sans outil, Échap et le changement d'outil passent
    tous par `_select_building` ;
  - le repère vit hors de `WorldView` : un rafraîchissement du décor (statut
    d'un bâtiment) ne l'efface pas.
- **Tests** :
  - `render_test.gd` : `show_cell` place le repère au centre de la case, cadre
    à 4 instances + jeton, `clear` le masque, un second `show_cell` déplace
    sans dupliquer les nœuds ;
  - `info_panel_test.gd` : `Inspector.cell_of` sur le Centre, sur un bâtiment
    posé, sur un identifiant inconnu et sur une chaîne vide ;
  - `scene_test.gd` : `SelectionView` présente dans `main.tscn`.
- **Porte de sortie** : capture 1280×800 avec le Centre sélectionné montrant le
  cadre et le jeton, tests verts, mutations attrapées, structure verte, aucune
  règle d'âge 2 ou 3, aucun oracle neuf (aucune règle portée).
- **Limites connues** : un seul repère à la fois ; pas de contour épousant la
  forme du bâtiment ; le repère ne suit pas un bâtiment détruit (aucun
  bâtiment ne disparaît à l'âge 1).

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) le repère doit vivre hors de `WorldView`, sinon
  chaque reconstruction du décor l'efface ; (2) `main.gd` est à 285 lignes, la
  surbrillance doit tenir en moins de 15 lignes ; (3) le jeton doit dépasser le
  plus haut toit de l'âge 1 ; (4) une capture réelle doit montrer le repère.
- Corrections avant exécution : `SelectionView` séparé dans `main.tscn`,
  `_select_building` seul point de mise à jour, jeton à 1,4, capture relue.
  Relecture : **10/10**. Exécution autorisée.

## Temps 2 — Vérification du plan

- Branche `features/godot-selection-highlight` depuis `features/godot-info-panel`
  (`656972a`), dépôt propre.
- Tests de départ : **103 passés, 0 échec**, code 0.
- Sources relues : `godot/main.gd` (285 lignes), `godot/render/world_view.gd`
  (49), `godot/render/preview_view.gd` (39), `godot/render/primitive.gd` (94),
  `godot/application/inspector.gd` (12), `godot/main.tscn`,
  `godot/tests/render_test.gd` (147), `godot/tests/scene_test.gd` (19),
  `godot/tests/info_panel_test.gd` (125), `godot/tests/structure_test.gd` (90).
- Plus haut bâtiment de l'âge 1 : Centre, murs 0,5 + toit 0,36 = 0,86
  (`BuildingView.SPECS`). Le jeton à 1,4 avec un cône de 0,45 laisse le bas à
  1,175, au-dessus.

## Temps 3 — Plan de correction

- Aucun écart : `SelectionView` ne cite que `render` (`Primitive`,
  `CellPicker`), `Inspector` reste dans `application`, `main.gd` garde la
  orchestration. `Primitive.add_group` et `Primitive.cone` existent déjà.

## Temps 4 — Vérification du plan corrigé

- `SelectionView` dans `render` (cite `render` seulement) ; `Inspector.cell_of`
  dans `application` (cite `domain`) ; `main.gd` sous 300 lignes. Fichiers
  ≤ 300 lignes, fonctions ≤ 60 lignes.

## Temps 5 — Exécution

- **E1 — Repère** : `godot/render/selection_view.gd` (70 lignes) : cadre ambre
  de 4 barres (0,16 d'épaisseur, 1,32 de côté, à 0,04 du sol) et jeton cône à
  4 faces (rayon 0,2, hauteur 0,45, pointe vers le bas à 1,4). Un seul nœud
  `Marker` créé à la première sélection, déplacé ensuite ; `show_cell`,
  `clear`, `visible_cell`, `is_shown`. Aucun état de simulation lu.
- **E2 — Sélection** : `Inspector.cell_of` (21 lignes avec `NO_CELL`) rend la
  case d'un bâtiment ou `(-1, -1)`. `main.tscn` ajoute `SelectionView` (frère
  de `PreviewView`) ; `main.gd` (295 lignes) : `_select_building` déplace ou
  efface le repère puis rafraîchit le panneau ; le clic gauche sans outil,
  Échap et le changement d'outil passent tous par `_select_building`.
  Incident de test : `scene_test` ajoutait la scène à `Engine.get_main_loop()`
  nul pendant `_init`, le test passait sans rien vérifier ; corrigé en
  affectant les cinq nœuds dans `_ready` (plus de `@onready`) pour appeler
  `_ready()` hors arbre — le test vérifie maintenant vraiment le câblage.
- **E3 — Tests** : `render_test.gd` (174 lignes, +1 test : position du repère,
  4 barres, jeton, déplacement sans doublon, effacement) ;
  `info_panel_test.gd` (+3 assertions `cell_of` : Centre, bâtiment posé,
  inconnu, vide) ; `scene_test.gd` (+1 test : `SelectionView` présente,
  sélection du Centre marque sa case, désélection l'efface). Vérifié :
  **105 passés, 0 échec**, code 0.
- **E4 — Capture et scène réelle** : clic simulé sous xvfb sur le Centre :
  `selected=colony-center`, panneau « Centre de colonie — opérationnel » /
  « Aucun poste de travail. », `marker_cell=(12, 12)`, `marker_pos=(12.5, 0.0,
  12.5)` ; Échap : `shown=false`. Capture 1280×800 regardée : cadre ambre
  autour du Centre et jeton ambre au-dessus, lisibles sans masquer le
  bâtiment ni le panneau.
- **E5 — Mutations** (chacune attrapée, puis restaurée) :
  - M1 `SelectionView.show_cell` ne déplace pas le repère → 1 échec ;
  - M2 `SelectionView.clear` ne masque pas → 1 échec ;
  - M3 `Inspector.cell_of` rend toujours `NO_CELL` → 2 échecs ;
  - M4 `main._select_building` n'appelle pas `show_cell` → 1 échec ;
  - M5 cadre à 2 barres au lieu de 4 → 1 échec.
  Contrôles après restauration : `pnpm run oracle:godot` → 21 oracles écrits
  (inchangés), eslint 0, `--import` 0, **105 passés, 0 échec**, code 0.
  Tailles : `main.gd` 295, `selection_view.gd` 70, `inspector.gd` 21,
  `render_test.gd` 174, `info_panel_test.gd` 129, `scene_test.gd` 36.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (repère isolé dans `render`, un seul nœud déplacé),
  propreté 2 (aucun état de simulation lu, aucun nœud recréé, `main.gd` sous
  300), cohérence 2 (même palette ambre que les repères de gisements, même
  style de primitives), logique 2 (`_select_building` seul point de mise à
  jour, repère hors de `WorldView` donc conservé au rafraîchissement du
  décor), structure 2 (couches respectées, 105 tests verts, 5 mutations
  attrapées).
- Boucle bornée : un test de scène faussement vert corrigé (affectation des
  nœuds dans `_ready`) ; aucune dérive d'oracle.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : capture avec repère lisible, 105 tests verts, 5 mutations
  attrapées, aucune règle d'âge 2 ou 3, aucun oracle neuf (aucune règle
  portée).
- Reporté, avec raison :
  - Contour épousant la forme du bâtiment : le cadre de case suffit et reste
    lisible à toutes les distances.
  - Repère qui suit un bâtiment détruit : aucun bâtiment ne disparaît à
    l'âge 1.
  - Sélection multiple ou liste de bâtiments : une seule sélection suffit
    pour l'instant.
- Clôture : branche `features/godot-selection-highlight`, un commit, fiche +
  STATE.

## Vérifié

- `pnpm run oracle:godot` → 21 oracles écrits (inchangés).
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **105 passés, 0 échec**, code 0.
- Mutations locales (5) → 1 ou 2 échecs chacune, puis restaurées et
  **105 passés**.
- Capture 1280×800 de la scène réelle regardée : cadre ambre autour du Centre
  et jeton au-dessus, panneau « Centre de colonie — opérationnel ».
- Clic simulé sur le Centre (xvfb) : repère à (12, 12), Échap l'efface.

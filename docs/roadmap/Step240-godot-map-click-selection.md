# Step240 — Godot : clic sur les éléments de la carte (habitants, cerfs, gisements, forêt)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`), focus âge 1 uniquement,
demande du propriétaire (2026-12-17) : « Je n'arrive toujours pas à cliquer
sur les éléments comme habitants / cerfs etc. ». Branche
`features/godot-map-click-selection` (empilée sur
`features/godot-inventory-panel`, `54be021`), un commit, non poussé.

## Temps 1 — Plan

- **But** : un clic gauche sans outil sélectionne ce que le joueur montre sur
  la carte : un bâtiment (déjà fait), mais aussi un troupeau de cerfs, un
  buisson à baies, un gisement de pierre ou de bois, une forêt et un habitant
  en mouvement (ouvrier, manœuvre, porteur, habitant sans poste).
- **Lecture seule** : aucune règle de jeu ne change ; seuls l'affichage, le
  panneau d'information et le repère de sélection sont touchés.
- **Cibles d'une case** (`Inspector`) : `target_at(state, cell)` rend
  `{type: "building" | "food" | "stone" | "wood" | "forest", ...}` ; priorité
  bâtiment > gisement > forêt. `refresh_target` revalide après un tick : un
  troupeau déplacé garde son aire d'origine (`home`) et sa case suit ; un
  gisement épuisé, un bâtiment retiré ou un troupeau disparu vident la cible.
  Foret = ellipse de `WorldContent.WORLD_CONFIG["forests"]` ; total de bois
  lu sur les gisements de la zone.
- **Habitants** : chaque jeton de `WorkerView` et `WorkCycleView` porte sa
  cible en méta `target` (`TokenTargets` : rôle, clé stable, champs) ; un
  nouveau `TokenPicker` projette les jetons à l'écran et garde le plus proche
  dans un rayon en pixels proportionnel à sa taille (minimum 12 px). Le jeton
  passe avant la case. Un jeton disparu vide la sélection.
- **Textes** : nouveau `SelectionCopy` (titre et ligne par cible) ;
  `InfoCopy` met à jour l'invite ; `InfoPanel.set_target` accepte toute cible
  et `set_building` délègue pour garder les tests existants.
- **Contrôleur** : nouveau `SelectionController` (cible, bâtiment retenu pour
  la priorité `P`, choix au clic, revalidation, repère). `SelectionView`
  ajoute `show_point` pour suivre un habitant en mouvement.
- **Fichiers** : `inspector.gd`, `colony_inventory.gd` (`worker_row`,
  `manoeuvre_row`), `token_targets.gd`, `token_picker.gd`,
  `selection_controller.gd`, `selection_copy.gd`, `selection_view.gd`,
  `worker_view.gd`, `work_cycle_view.gd`, `info_panel.gd`, `info_copy.gd`,
  `main.gd` (300 lignes, plafond tenu), `selection_test.gd`,
  `selection_tokens_test.gd`, `run.gd`.
- **Tests** : `selection_test.gd` (4 : cibles de case et revalidation ;
  totaux de forêt et textes ; panneau ; scène réelle avec un cerf) ;
  `selection_tokens_test.gd` (4 : choix du jeton ouvrier et texte ;
  manœuvre, chauffage et colis ; habitants sans poste ; contrôleur, repère
  qui suit et clic sur jeton prioritaire).
- **Vérification** : `godot --headless --path godot --script
  res://tests/run.gd`, `--import`, `pnpm run oracle:godot`,
  `npx eslint tools/godot`, structure (≤ 300 lignes/fichier, ≤ 60/fonction),
  4 mutations, capture 1280×800 regardée.
- **Porte de sortie** : 220 tests verts, 21 oracles sans diff, capture avec un
  cerf puis un habitant sélectionnés, mutation attrapée.
- **Limites connues** : un seul élément à la fois ; les habitants sont des
  rôles visibles, pas des personnes nommées ; pas de sélection au rectangle ;
  les routes et le sol nu ne sont pas des cibles ; le rayon de clic suit le
  zoom (jeton plus facile à viser de près).

## Temps 2 — Vérification du plan

- Branche `features/godot-map-click-selection` depuis
  `features/godot-inventory-panel` (`54be021`), dépôt propre (hors les deux
  fichiers non suivis habituels).
- Tests de départ : **212 passés, 0 échec**, code 0.
- Sources relues : `main.gd` (300 lignes), `inspector.gd`, `info_panel.gd`,
  `info_copy.gd`, `colony_inventory.gd`, `selection_view.gd`,
  `worker_view.gd` (286 lignes), `work_cycle_view.gd` (98 lignes),
  `token` des jetons, `WorldContent.WORLD_CONFIG`, `GatheringContent`,
  `Herds`, `FoodGrounds`, `WorkCycles`, `structure_test.gd`.
- Écarts relevés :
  1. `main.gd` est déjà à 300 lignes : toute ligne ajoutée exige de déplacer
     la logique de sélection hors de `main.gd` (`SelectionController`).
  2. `worker_view.gd` (286 lignes) ne peut pas porter le balayage écran :
     `TokenPicker` séparé.
  3. Un test neuf fait 351 lignes : la limite de 300 lignes l'interdit →
     deux suites (`selection_test.gd`, `selection_tokens_test.gd`).

## Temps 3 — Plan de correction

- Pour (1) : `SelectionController` porte cible, bâtiment retenu, choix,
  revalidation et repère ; `main.gd` appelle `choose_at`, `choose` et
  `refresh` ; `_refresh_info` ne lit que la cible courante. `main.gd`
  remplace `_selected_building` par `_selection.selected_building`.
- Pour (2) : `TokenPicker` (render) projette les enfants des deux vues qui
  portent une méta `target` ; `TokenTargets` construit les descripteurs ;
  `WorkerView`/`WorkCycleView` posent la méta à la création du jeton.
- Pour (3) : séparer les tests de case et de jetons dans deux fichiers.
- Aucun autre écart : le plan n'ajoute aucune règle et ne touche aucun
  oracle.

## Temps 4 — Vérification du plan corrigé

- `main.gd` : 300 lignes après remaniement (revalidation par trame appelée
  avant `_advance_time`, `_refresh_info` sans revalidation).
- `WorkerView` : 297 lignes ; `WorkCycleView` : 100 lignes ;
  `SelectionController` : 69 lignes ; `TokenPicker` : 77 lignes ;
  `TokenTargets` : 58 lignes.
- Tests de départ relancés : **212 passés, 0 échec**.

## Temps 5 — Exécution

1. `Inspector` : `target_at`, `refresh_target`, `target_cell`,
   `forest_zone_at`, `forest_totals` + tests de case.
2. `TokenTargets` + `TokenPicker` + méta `target` dans `WorkerView` et
   `WorkCycleView` + `ColonyInventory.worker_row`/`manoeuvre_row`.
3. `SelectionCopy`, `InfoPanel.set_target`, `InfoCopy` (invite et aucun
   élément), `SelectionView.show_point`.
4. `SelectionController` et branchement `main.gd` (clic sans outil, `P`,
   `Échap`, changement d'outil, revalidation par trame).
5. Tests `selection_test.gd` (4) et `selection_tokens_test.gd` (4), ajout
   dans `run.gd`.
6. Vérifications après chaque pas : `--import` puis `tests/run.gd`.
- Vérifié à chaque étape : tests verts en fin de pas (structure comprise).

## Temps 6 — Plan de correction / amélioration

- **Structure** : premier passage à 301 lignes pour `main.gd` et 351 pour la
  suite de tests → corrigé (300 lignes, deux suites de 157 et 216 lignes).
- **Revalidation** : un jeton disparu ou un troupeau déplacé met le panneau
  à jour dès la trame suivante (`refresh` rend un booléen) sans alourdir
  `main.gd`.
- **Vérifications finales** :
  - `godot --headless --path godot --import` : 0 erreur / 0 `SCRIPT ERROR`.
  - `tests/run.gd` : **220 passés, 0 échec**, code 0.
  - `pnpm run oracle:godot` : 21 oracles, aucun diff.
  - `npx eslint tools/godot` : 0.
  - Structure : `selection_copy` 230, `inspector` 144, `colony_inventory`
    162, `selection_view` 83, `worker_view` 297, `work_cycle_view` 100,
    `selection_controller` 69, `token_picker` 77, `token_targets` 58,
    `selection_test` 157, `selection_tokens_test` 216, `main` 300 ;
    fonctions ≤ 60.
  - 4 mutations attrapées puis restaurées :
    1. terrain de nourriture ignoré dans `target_at` → 215 passés,
       5 échecs ;
    2. choisir un jeton rend toujours vide → 218 passés, 2 échecs ;
    3. `choose_at` ignore les jetons → 219 passés, 1 échec ;
    4. troupeau déplacé non suivi dans `refresh_target` → 219 passés,
       1 échec.
  - Capture 1280×800 regardée (`~/scratch/builds/nova/shots/shot-0001.png`,
    `shot-0002.png`), gouverneur à 4× puis pause, clic réel poussé dans la
    vue (`get_viewport().push_input`) :
    - `shot-0001` : clic sur le cerf de (21,15) ; le troupeau a bougé d'une
      case au tick suivant, le cadre et le jeton ont suivi à (21,16) ; le
      panneau affiche « Troupeau de cerfs (21,16) » et « Gibier : 800/800 ·
      troupeau mobile dans un rayon de 2 autour de (21,15). » ;
    - `shot-0002` : clic sur un habitant ; cadre autour du jeton près du feu
      de camp (13,11) ; le panneau affiche « Habitant — Sans poste » et « Se
      rassemble autour du feu de camp (13,11). ».
- **Amélioration reportée** : sélection nominative des habitants (le modèle
  n'a pas de personnes nommées) ; sélection multiple au rectangle ; clic sur
  les routes et le sol nu.
- **Clôture** : porte de sortie prouvée ; commit unique sur la branche.

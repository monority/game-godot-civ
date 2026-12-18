# Step209 — Godot : caméra, entrée joueur et pose (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, décision du propriétaire (2026-12-16). Branche
`features/godot-camera-input` (empilée sur `features/godot-opening`), un
commit, non poussé.

## Temps 1 — Plan

- **Objectif** : passer d'une scène fixe à une scène jouable de l'âge 1 :
  caméra libre autour de la carte, case visée à la souris, choix de l'objet à
  poser, validation et paiement de la pose (bâtiments et routes), rendu de
  tous les bâtiments de l'âge 1 et des routes. Le temps du jeu (tick) reste
  au lot suivant : ici, poser dépense le stock et crée un chantier visible.
- **Décisions de conception** :
  - **Domaine** — portage de `placer` de `src/domain/building/placement.ts`
    (âge 1 + portes génériques âge/techno) et de `placeBuilding` /
    `placeRoads` de `src/domain/simulation/commands.ts` :
    - `godot/domain/resource/resource_stock.gd` : aides `deduct_*`
      (plafonnées à zéro, rendent le montant pris), comme `resource.ts`.
    - `godot/domain/simulation/game_state.gd` : `age`, `building_counter`,
      `road_counter`, `researched_techs` (défauts : âge 1, compteurs à 1).
    - `godot/domain/building/placement.gd` (`Placement`) :
      `validate_placement(state, type, x, y)` et `validate_roads(state, cells)`
      rendent `{ok, reason}` ; ordre des refus identique au TS (type inconnu,
      Centre déjà posé, âge, techno, sol : bornes, case bloquée, gisement,
      occupation ; puis bourse : argent, eau, bois, planches, pierre).
    - `godot/domain/simulation/commands.gd` (`Commands`) :
      `place_building(state, type, x, y)` (valide, pose le Centre via
      `Opening.place_colony_center` ou paie le prix de l'âge courant puis crée
      `building-N`), `place_roads(state, cells)` (cases uniques triées, paie
      `RoadContent.money_cost_per_cell(age)` — gratuit en âge 1 — puis crée
      `road-N`). Un refus ne modifie rien.
  - **Rendu** — `godot/render/camera_rig.gd` (`CameraRig`, pose pure : cible,
    lacet, pente, distance ; `apply(camera)`, `orbit(dx, dy)`,
    `zoom(steps)`, `move_ground(droite, avant, pas)`, `reset(world)`) ; cible
    bornée à la carte. `godot/render/cell_picker.gd` (`CellPicker.pick_cell`
    calcule le rayon depuis la caméra, le fov et la taille de vue, sans
    viewport : testable sans écran). `godot/render/preview_view.gd`
    (`PreviewView`, dalle de survol verte ou rouge).
    `godot/render/building_view.gd` passe à une table de formes pour les huit
    bâtiments de l'âge 1 (Centre, dépôt, maison, hutte de cueillette, camp de
    chasseurs, puits, camp de bûcherons, carrière) ; un bâtiment non
    opérationnel est rendu en couleurs de chantier (`site_count`).
    `godot/render/road_view.gd` (`RoadView`, dalles de route).
    `WorldView.refresh(state)` vide ses enfants avant de reconstruire.
  - **Interface** — `godot/ui/action_copy.gd` (`ActionCopy`, textes français
    des refus et des poses) ; `godot/ui/toolbar.gd` (`Toolbar`, calque :
    stock bois/pierre, boutons des sept bâtiments de l'âge 1 dans l'ordre du
    catalogue — touches 1 à 7 —, bouton Route (R), bouton Annuler (Échap),
    ligne de statut).
  - **Entrée** (`main.gd`) — molette : zoom ; glisser bouton droit : tourner ;
    glisser bouton milieu : déplacer ; ZQSD (codes physiques, donc AZERTY et
    QWERTY) ou flèches : déplacer ; C : recadrer ; 1–7 : bâtiment ; R : route ;
    Échap : annuler ; clic gauche : poser le bâtiment choisi, ou glisser pour
    tracer une route et relâcher pour la poser. Survol : case et validité
    montrées par `PreviewView` et la ligne de statut. Refus : raison en
    français dans la ligne de statut.
- **Étapes** :
  - **E1** — domaine (`ResourceStock`, `GameState`, `Placement`, `Commands`) +
    `tools/godot/gen-placement-oracle.mjs` → `placement_oracle.json`
    (validation de pose, validation de route, commande bâtiment, commande
    route) + `placement_test.gd` (2 tests) + `commands_test.gd` (2 tests) +
    `oracle:godot`. Critère : parité complète à l'oracle, tests verts.
  - **E2** — `CameraRig`, `CellPicker`, `PreviewView` + `camera_rig_test.gd`
    (pose initiale, rotation, zoom, déplacement borné, recadrage, sélection
    de case). Critère : tests verts.
  - **E3** — `BuildingView` (8 types + chantiers), `RoadView`,
    `WorldView.refresh`, `render_test.gd` mis à jour. Critère : tests verts.
  - **E4** — `ActionCopy`, `Toolbar`, `toolbar_test.gd`, `main.tscn`
    (`PreviewView`, `Toolbar`), `main.gd` (entrée, pose, rafraîchissement),
    `scene_test.gd`. Critère : tests verts, `--import` 0.
  - **E5** — Capture (scène initiale puis pose temporaire de tous les
    bâtiments et de routes, retirée avant commit), mutations (règle de pose,
    débit, borne caméra, filtre de case), oracle, eslint, import, tests, fiche
    et STATE, commit.
- **Limites connues du plan** :
  - Pas de tick : un chantier reste `underConstruction`, les stocks ne
    remontent pas. Lot suivant (Step210).
  - Pas de démolition, pas de pause/activation, pas de recherche, pas de
    passage d'âge : commandes des lots suivants.
  - Le refus `insufficientMoney` est porté mais aucun bâtiment livré n'a de
    coût en argent, donc il n'est pas atteignable par le catalogue.
  - L'inspection d'une case (sans outil) n'est pas encore portée.
- **Porte de sortie** : tests verts, parité `Placement`/`Commands` à l'oracle
  TS, caméra bornée et testée, cuisine d'interface testée, capture lisible
  avec barre d'outils et bâtiments, mutations attrapées, structure verte,
  aucune règle d'âge 2 ou 3 ajoutée.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) `BuildingView` avec huit types en code répété
  dépasserait 300 lignes ; (2) reconstruire la vue à chaque pose dupliquerait
  les nœuds si `WorldView` ne vide pas ses enfants ; (3) la sélection de case
  et la caméra doivent se tester sans écran, donc sans `Viewport` ni `Input`
  dans le calcul.
- Corrections avant exécution : `BuildingView` piloté par une table de formes
  (`walls`, `roof` prisme ou cône, `base` boîte ou cylindre, ou aucune) ;
  `WorldView.refresh` unique qui libère ses enfants (test de non-duplication) ;
  `CameraRig` en pose pure et `CellPicker` qui prend la taille de vue en
  paramètre ; textes joueur dans `ui/action_copy.gd`, jamais dans le domaine.
  Relecture : **10/10** (élégance 2, propreté 2, cohérence 2, logique 2,
  structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Basculé sur `features/godot-camera-input` depuis `features/godot-opening`
  (`9cd6301`), dépôt propre.
- Tests de départ : **72 passés, 0 échec**, code 0
  (`godot --headless --path godot --script res://tests/run.gd`).
- Sources relues : `src/domain/building/placement.ts` (site, bourse,
  `validatePlacement`, `validateRoads`), `src/domain/simulation/commands.ts`
  (`applyPlaceBuilding`, `applyPlaceRoads`), `src/domain/resource/resource.ts`
  (débits), `src/renderer/orbit.ts` (angles, bornes), `src/renderer/picking.ts`
  (rayon au sol), `src/app/input/pointer.ts` (survol, pose, tracé de route),
  `src/app/input/keyboard.ts` (touches), `godot/domain/simulation/opening.gd`,
  `godot/domain/building/building.gd`, `godot/render/*.gd`,
  `godot/content/building_content.gd`, `godot/content/price_content.gd`,
  `godot/content/road_content.gd`.
- Écarts trouvés entre le plan et les sources :
  1. `hasDepositAt` TS exige `remaining > 0` (gisement épuisé = case libre pour
     la pose) ; `Deposits.has_deposit_at` le fait déjà — conforme.
  2. L'ouverture TS garde `buildingCounter = 1` et `roadCounter = 1` après
     `placeColonyCenter` (identifiants fixes) — `Opening` Godot le fait aussi.
  3. `validatePlacement` TS vérifie la techno **avant** le sol et la bourse,
     et l'âge avant la techno — ordre à respecter.
  4. Le refus `insufficientMoney` n'a aucun cas atteignable (tous les
     bâtiments du catalogue ont `money_cost = 0`) — limite dite dans le plan.

## Temps 3 — Plan de correction

1. `Placement.validate_placement` suit l'ordre TS exact (type, Centre, âge,
   techno, sol, bourse) et les messages restent les codes TS.
2. L'oracle `placement_oracle.json` construit ses états avec
   `createInitialState(config, { opening: "village" })`, pose le Centre par
   `placeColonyCenter` sauf pour le cas « pose du Centre par commande », et
   fixe les stocks/âge directement ; il compare `{ok, reason}` (raison vide
   quand ok) pour uniformiser la forme côté Godot.
3. `GameState` garde ses défauts âge 1 / compteurs 1 : `GameOpening` n'a pas
   besoin de les écrire ; c'est vérifié par la comparaison d'état de
   `commands_test`.
4. La capture E5 se fera en deux temps : image de la scène réelle (barre
   d'outils + Centre + dépôt), puis image avec une pose temporaire (non
   commitée) de tous les types et de routes pour contrôler les formes.
5. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `Placement`, `Commands`,
  `ResourceStock` dans `domain` (citent `content`, `domain`) ; `CameraRig`,
  `CellPicker`, `PreviewView`, `BuildingView`, `RoadView`, `WorldView` dans
  `render` (citent `content`, `domain`, `render`) ; `ActionCopy`, `Toolbar`
  dans `ui` (citent `content`, `domain`, `render`, `ui`) ; `main.gd` hors
  couches, assemble. Un `class_name` par fichier, fichiers ≤ 300 lignes,
  fonctions ≤ 60 lignes, aucune entrée/sortie ni `Input` dans le domaine.
- Tests de départ toujours verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `ResourceStock` : `deduct_food`, `deduct_water`, `deduct_money`,
  `deduct_wood`, `deduct_planks`, `deduct_stone` (plafonnés à zéro, rendent le
  montant pris). `GameState` : `age`, `building_counter`, `road_counter`,
  `researched_techs`. `godot/domain/building/placement.gd` (`Placement` :
  `validate_placement`, `validate_roads`). `godot/domain/simulation/commands.gd`
  (`Commands` : `place_building`, `place_roads`).
  `tools/godot/gen-placement-oracle.mjs` → `placement_oracle.json`
  (`placement_cases` 19, `road_cases` 8, `place_building_cases` 9,
  `place_road_cases` 4 ; l'oracle ajoute les cas d'ordre `age_before_site` et
  `tech_before_site` prévus au temps 3) ajouté à `oracle:godot`.
  `placement_test.gd` (2), `commands_test.gd` (2), aides partagées
  `state_from_case` / `state_snapshot` dans `test_case.gd`, inscrits dans
  `run.gd`. Vérifié : `pnpm run oracle:godot` → seize oracles, `eslint` 0,
  `--import` 0, **76 passés**.
- **E2** — `godot/render/camera_rig.gd` (`CameraRig`), `godot/render/cell_picker.gd`
  (`CellPicker`), `godot/render/preview_view.gd` (`PreviewView`),
  `camera_rig_test.gd` (3 : pose/rotation/zoom/déplacement borné/recadrage ;
  choix de la case par rayon ; dalle de survol). Incident corrigé : le zoom
  ne prenait pas le signe attendu (un cran positif rapproche désormais) et
  n'appliquait qu'un cran par appel → boucle bornée sur `absi(steps)`.
  Vérifié : **79 passés**.
- **E3** — `BuildingView` par table de formes (8 types, `counts`,
  `site_count`), `godot/render/road_view.gd` (`RoadView`), `WorldView.refresh`
  (vide puis reconstruit, ajoute `Roads`), `render_test.gd` mis à jour (tous
  les types, route, rafraîchissement sans doublon). Écart corrigé : le nom
  des groupes opérationnels est `<Type>WorkWalls` (et `<Type>SiteWalls` pour
  un chantier). Vérifié : **80 passés**.
- **E4** — `godot/ui/action_copy.gd` (`ActionCopy`), `godot/ui/toolbar.gd`
  (`Toolbar`), `toolbar_test.gd` (2), `main.tscn` (`PreviewView`, `Toolbar`),
  `main.gd` (caméra, survol, touches, pose, tracé de route),
  `scene_test.gd` mis à jour. Vérifié : `--import` 0, **82 passés**.
- **E5** — Capture de la scène réelle en 1280×800 (`--size 1280x800`) :
  stocks « Bois 30 · Pierre 0 » en haut à gauche, aide et neuf boutons en bas,
  Centre et dépôt visibles. Deux défauts corrigés après la première image :
  calque ancré avec marges (`set_anchors_and_offsets_preset` sur le
  `MarginContainer`), et capture par défaut 1280×720 qui recadrait la scène
  1280×800 (la capture de contrôle est refaite en 1280×800 ; la fenêtre du
  jeu reste 1280×800). Capture temporaire (non commitée) avec les sept
  bâtiments posés et des routes : les sept formes se distinguaient mal car
  les chantiers partageaient deux gris → les couleurs du type sont désormais
  teintées vers le gris (`_paint`), la route éclaircie, la dalle rouge et le
  bouton sélectionné vérifiés à l'image. Temporaire retiré, 82 tests verts.
  Mutations (toutes attrapées, 1 échec chacune, code 1, puis restaurées) :
  - M1 `Placement` : gisement de nourriture retiré du sol → `deposit_blocked`
    échoue (81 passés, 1 échec) ;
  - M2 `Commands` : débit du bois retiré → `build_quarry` et `build_depot`
    échouent (81 passés, 1 échec) ;
  - M3 `CameraRig` : bornes de cible retirées → « pan borne en x/z » échoue ;
  - M4 `CellPicker` : borne du monde retirée → coin haut de l'écran échoue ;
  - M5 `Toolbar` : second clic n'annule plus → « second clic annule » échoue.
  Contrôles complets après restauration : `pnpm run oracle:godot` (seize
  oracles), `npx eslint tools/godot` 0, `--import` 0, **82 passés, 0 échec**,
  code 0. Tailles : `placement.gd` 136 lignes, `commands.gd` 53,
  `camera_rig.gd` 101, `cell_picker.gd` 62, `preview_view.gd` 39,
  `building_view.gd` 128, `road_view.gd` 28, `world_view.gd` 49,
  `action_copy.gd` 63, `toolbar.gd` 132, `main.gd` 237 ; fonctions sous 60
  lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (pose pure `CameraRig`/`CellPicker`, table de formes
  unique pour les huit bâtiments), propreté 2 (`WorldView.refresh` libère ses
  enfants, aucun code temporaire, aides d'état partagées), cohérence 2
  (oracle TS pour la validation et les commandes, codes de refus identiques,
  textes joueur dans `ui`), logique 2 (ordre TS des refus, compteurs et prix
  de l'âge courant, cible bornée à la carte), structure 2 (couches
  respectées, fichiers et fonctions sous les plafonds, un `class_name` par
  fichier).
- Boucle bornée : deux corrections visuelles (ancrage du calque, teinte des
  chantiers) et un défaut de zoom corrigé en E2 ; rien d'autre à reprendre.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : 82 tests verts, parité `Placement`/`Commands` à l'oracle
  TS, caméra bornée et testée, barre d'outils testée, capture 1280×800
  regardée (scène réelle et pose témoin temporaire), 5 mutations attrapées,
  aucune règle d'âge 2 ou 3 ajoutée.
- Reporté, avec raison :
  - Tick de l'âge 1 (chantiers qui avancent, production, consommation,
    population, stocks qui remontent, pause/vitesse) : Step210.
  - Démolition, pause/activation d'un bâtiment, recherche, passage d'âge :
    commandes des lots suivants.
  - Inspection d'une case sans outil, portée affichée des postes : lots
    d'information au joueur.
  - `insufficientMoney` : porté mais aucun bâtiment livré n'a de coût en
    argent, donc pas de cas d'oracle.
- Clôture : branche `features/godot-camera-input`, un commit, fiche + STATE
  mis à jour.

## Vérifié

- `pnpm run oracle:godot` → seize oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **82 passés, 0 échec**, code 0.
- Capture `game-build.sh shots --project godot --name nova --size 1280x800`
  → 6 PNG 1280×800 ; images regardées : scène réelle (stocks, aide, boutons,
  Centre, dépôt) et pose témoin temporaire (sept types, routes, dalle rouge,
  bouton choisi), temporaire retiré avant commit.
- Mutations locales (5) → 1 échec chacune, code 1, puis restaurées et
  **82 passés**.

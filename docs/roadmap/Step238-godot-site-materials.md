# Step238 — Godot : matériaux portés au chantier (action 3), âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : option A retenue — « Matériaux portés au chantier :
le coût n'est plus débité à la pose. Un manœuvre prend le bois/pierre au
Centre, marche jusqu'au chantier, livre, puis construit. L'action 3 devient
réelle. » Branche `features/godot-site-materials` (empilée sur
`features/godot-water-cycle`, `6be2ef1`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : `Commands.place_building` débite le bois, les planches et la
  pierre dès la pose. Un manœuvre marche ensuite du Centre au chantier pour
  le décor (`Building.travel_ticks_left`, `WorkerView`), mais aucun matériau
  ne quitte le stock : l'action 3 « Porter les matériaux » est visuelle
  seulement.
- **Objectif** :
  - nouveau drapeau `GameState.site_materials_carried` (faux par défaut pour
    garder les oracles TS et les tests à drapeau faux ; vrai dans
    `GameOpening.build`, comme `work_cycles_take_stock`) ;
  - drapeau vrai : la pose ne débite plus le bois, les planches ni la
    pierre (l'argent et l'eau restent débités à la pose, nuls à l'âge 1) ;
    la validation de pose compte les matériaux **promis** aux chantiers
    déjà posés dont les matériaux ne sont pas encore pris (pas de double
    dépense) ;
  - un manœuvre (le pool existant, un par chantier dans l'ordre de la file)
    prend les matériaux au Centre au départ du trajet : le stock baisse à ce
    moment-là ; si le stock ne suffit pas, le chantier attend au Centre et
    rien n'est débité ;
  - le trajet reste `ConstructionTravel.travel_ticks` (1 case/tick à pied,
    2 par route reliée) ; à l'arrivée (`travel_ticks_left` à 0) les matériaux
    sont livrés et la construction suit comme aujourd'hui (tick de portage
    puis cadence doublée) ;
  - le porteur est visible avec un sac de la couleur du matériau dominant
    (`wood`, `stone`, `planks`) pendant le trajet chargé ; le panneau dit
    « En attente de matériaux » quand le stock manque au départ ;
  - drapeau faux : comportement d'avant, à l'identique (débit à la pose,
    aucun sac, mêmes textes).
- **Fichiers** :
  - `godot/domain/building/site_materials.gd` (neuf) : `cost`, `pending_cost`,
    `needs_carry`, `take`, `load_kind` ; aucune règle TS touchée.
  - `godot/domain/building/building.gd` : champ `materials_taken := false`
    (hors snapshots).
  - `godot/domain/simulation/game_state.gd` : `site_materials_carried := false`.
  - `godot/domain/simulation/commands.gd` : débit des matériaux seulement si
    le drapeau est faux ; `materials_taken = true` dans ce cas.
  - `godot/domain/building/placement.gd` : bourse moins les matériaux
    promis (`SiteMaterials.pending_cost`).
  - `godot/domain/simulation/tick.gd` : `_advance_construction` prend les
    matériaux (`SiteMaterials.take`) avant de consommer le trajet ; sans
    prise, le chantier attend.
  - `godot/application/game_opening.gd` : `site_materials_carried = true`.
  - `godot/render/person_mesh.gd` : ouvrier chargé (`worker:wood`,
    `worker:stone`, `worker:planks`) avec sac ; couleur `planks`.
  - `godot/render/worker_view.gd` : signature `w:x,y:charge`, jeton chargé
    pendant le trajet.
  - `godot/ui/info_copy.gd` : ligne « En attente de matériaux ».
  - `godot/tests/site_materials_test.gd` (neuf, 6 tests), adaptations des
    tests qui supposaient le débit à la pose avec l'ouverture réelle
    (`healer_test`, `tick_test`, `water_source_test`, `campfire_test`,
    `governor_test`), `godot/tests/run.gd`.
  - `docs/design/age1-villager-actions.md` (action 3 → Fait, §3),
    `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. drapeau vrai : pose sans débit, promesse comptée dans la validation
     (deuxième maison refusée si le stock promis ne suffit pas), pierre
     comprise (camp de chasseurs), drapeau faux inchangé ;
  2. trajet : prise au premier tick sous manœuvre, trajet de 4 ticks, tick
     d'arrivée = portage, chantier opérationnel au tick suivant, stock
     débité une seule fois ;
  3. stock mangé avant le départ : le chantier attend au Centre, rien n'est
     débité, puis part dès que le stock revient ;
  4. rendu : ouvrier avec sac pendant le trajet chargé, sans sac à
     l'arrivée ; panneau « En attente de matériaux » ;
  5. suite réelle (ouverture + gouverneur) sur 400 ticks : audit sain, bois
     et pierre jamais négatifs, aucun chantier bloqué, population tenue.
- **Oracles** : aucune règle TS touchée ; dans les fixtures,
  `site_materials_carried` reste faux (défaut), donc la pose débite à la
  pose comme avant : 21 fichiers sans diff attendus.
- **Porte de sortie** : `--import` 0 ; `tests/run.gd` vert (base 200) ;
  `pnpm run oracle:godot` 21 oracles sans diff ; `npx eslint tools/godot` 0 ;
  structure verte (≤ 300 lignes/fichier, ≤ 60 lignes/fonction) ; 4 mutations
  attrapées puis restaurées ; capture 1280 × 800 regardée (ouvrier chargé en
  route, barre des ressources lisible) ; fiche et `STATE.md` à jour ; commit
  unique sur `features/godot-site-materials`, non poussé.
- **Limites dites** :
  - un seul manœuvre à la fois par chantier (pool borné à 4) ; pas de
    porteur séparé ;
  - le trajet reste en `ConstructionTravel` (Manhattan ou route reliée) ;
    pas de `WalkRoute` pour éviter les murs ;
  - pas de remboursement des matériaux pris si un chantier est abandonné
    (aucune commande d'abandon joueur à l'âge 1) ;
  - les matériaux n'ont pas de jeton propre sur le dos de l'ouvrier : un sac
    de la couleur du matériau dominant (bois avant pierre avant planches).

## Temps 2 — Vérification du plan

- **État git** : HEAD `6be2ef1` sur `features/godot-campfire-upkeep` (aucun
  commit Step237) ; branche neuve `features/godot-site-materials` créée
  depuis `6be2ef1`. Arbre propre hors `docs/BILAN-GODOT-2026-12-17.md` et
  `docs/roadmap/Step237-godot-campfire-upkeep.md` (non suivis, ne pas
  committer).
- **Tests de départ** (`timeout 240 godot --headless --path godot --script
  res://tests/run.gd`) : **200 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
- **Sources lues** : `commands.gd`, `placement.gd`, `building.gd`,
  `site_progress.gd`, `construction_travel.gd`, `construction_queue.gd`,
  `tick.gd`, `game_state.gd`, `game_opening.gd`, `building_content.gd`,
  `price_content.gd`, `opening_content.gd`, `worker_view.gd`,
  `person_mesh.gd`, `primitive.gd`, `info_copy.gd`, `heating.gd`,
  `manoeuvres.gd`, `commands_test.gd`, `placement_oracle.json`,
  `construction_travel_test.gd`, `worker_view_test.gd`, `healer_test.gd`,
  `tick_test.gd`, `water_source_test.gd`, `campfire_test.gd`,
  `governor_test.gd`, `governor_adaptive_test.gd`, `info_panel_test.gd`,
  `structure_test.gd`, `run.gd`, `docs/design/age1-villager-actions.md`,
  fiche Step236.
- **Vérification** : le plan tient. L'oracle `commands_test` compare l'état
  complet après `place_building` : le drapeau faux garde le débit à la pose,
  donc aucun diff d'oracle. Cinq tests à ouverture réelle supposent le débit
  immédiat : ils seront adaptés à la nouvelle règle (débit à la prise), pas
  affaiblis. Un point de vigilance : la validation compte les matériaux
  promis ; le gouverneur (score sur le stock brut) est vérifié par le test 5
  et la sonde.
- **Verdict** : OK.

## Temps 3 — Plan de correction

- **Écart 1 (relevé à l'exécution)** : cinq tests à ouverture réelle
  supposaient le débit à la pose (`tick_test`, `water_source_test`,
  `campfire_test`, `healer_test`, `governor_test`). Correction : ils
  vérifient maintenant l'absence de débit à la pose puis le débit à la
  prise (ou la baisse du stock) — même exigence, nouvelle règle.
- **Écart 2 (relevé à l'exécution)** : le test neuf choisissait des cases
  fixes dont une bloquée sur la carte de test. Correction : helper
  `_free_cells` qui prend les premières cases libres de la carte.
- **Écart 3** : le plan disait « ordre des identifiants » pour les
  chantiers ; `_advance_construction` parcourt la file
  `ConstructionQueue.ordered` (prioritaire d'abord) pour que la prise suive
  la priorité. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- **Relecture** : le plan corrigé ne change que le comportement économique
  d'un chantier (drapeau vrai) ; les oracles et les tests à drapeau faux
  gardent la loi TS. Les cinq tests adaptés gardent leurs assertions fortes
  (stock débité une fois, bâtiment opérationnel au bon tick).
- **Tests de départ** (`timeout 240 godot --headless --path godot --script
  res://tests/run.gd`) : **200 passés, 0 échec** (avant le lot), 0
  `SCRIPT ERROR`.
- **Verdict** : OK.

## Temps 5 — Exécution

- Pas 1 `godot/domain/building/site_materials.gd` (neuf) : `cost`,
  `pending_cost`, `needs_carry`, `can_take`, `waiting`, `take`,
  `load_kind`.
- Pas 2 `building.gd` (`materials_taken`), `game_state.gd`
  (`site_materials_carried`).
- Pas 3 `commands.gd` (débit seulement sans drapeau, `materials_taken`),
  `placement.gd` (bourse moins les promesses), `tick.gd` (prise au départ,
  attente si stock vide, ordre de la file), `game_opening.gd` (drapeau
  vrai).
- Pas 4 `person_mesh.gd` (`worker:<charge>` avec sac, couleur `planks`),
  `worker_view.gd` (signature `w:x,y:charge`, jeton chargé), `info_copy.gd`
  (« En attente de matériaux »).
- Pas 5 `godot/tests/site_materials_test.gd` (6 tests) + `run.gd` ;
  adaptations `tick_test`, `water_source_test`, `campfire_test`,
  `healer_test`, `governor_test`.
- Pas 6 doc : `docs/design/age1-villager-actions.md`, `docs/STATE.md`,
  cette fiche.
- **Vérifications** :
  - `godot --headless --path godot --import` : code 0, 0 `SCRIPT ERROR`.
  - `tests/run.gd` : **206 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
  - `pnpm run oracle:godot` : 21 oracles, aucun diff (`git status` sans
    fixture modifiée).
  - `npx eslint tools/godot` : code 0.
  - Structure (test vert) : `site_materials` 91 lignes, `worker_view` 286,
    `site_materials_test` 174, `info_copy` 117, `tick` 110, `placement`
    137, `commands` 73, `person_mesh` 69 ; fonctions ≤ 60.
  - 4 mutations attrapées puis restaurées :
    1. promesse ignorée dans la validation → 1 échec (maison 2 acceptée,
       promesse 8 au lieu de 5) ;
    2. prise jamais faite au départ → 7 échecs (bois non débité, attente
       fausse, sac absent, aucun matériau pris par le gouverneur) ;
    3. débit toujours à la pose → 9 échecs (stock pris deux fois, soldes
       faux) ;
    4. sac absent de la signature → 1 échec (ouvrier sans sac chargé).
  - Sonde 400 et 900 ticks (ouverture + gouverneur) : audit sain, 8
    habitants, satisfaction 100 ; 400 ticks bois 43 / pierre 296 ; 900
    ticks bois 298 / pierre 292 ; 0 tick en attente de matériaux ; 3
    chantiers au plus, 12 bâtiments opérationnels.
  - Capture 1280 × 800 regardée
    (`~/scratch/builds/nova/shots/shot-0001.png`, `shot-0003.png`,
    `shot-0005.png`, gouverneur actif à 4×, `main.gd` restauré après) :
    ticks 36, 39, 42, 8 habitants, satisfaction 100/100, bois 51 / 66 / 72,
    pierre 46 / 55 / 64, « Gouverneur pose : Cabane de guérisseur
    (10,12). », barre des ressources lisible ; recadrages
    `/tmp/site_crop_0001.png` à `0004.png` : ouvriers au centre et près de
    la maison ; le sac de l'ouvrier chargé n'est pas lisible à cette
    distance (quelques pixels), il est vérifié par le test (nœud `Pack`,
    nature `worker:wood`).

## Temps 6 — Résultat

- L'action 3 « Porter les matériaux » est livrée : avec le drapeau
  `site_materials_carried`, la pose ne débite plus les matériaux ; un
  manœuvre les prend au Centre au départ du trajet, marche chargé jusqu'au
  chantier, livre à l'arrivée, puis construit. La validation compte les
  matériaux promis ; sans stock le chantier attend au Centre. Sans le
  drapeau (oracles TS, 21 fichiers sans diff), la pose débite comme avant.
- Liste d'amélioration : vide pour ce lot ; limites reportées (un seul
  manœuvre par chantier, trajet en `ConstructionTravel` sans `WalkRoute`,
  aucun remboursement d'abandon, sac unique du matériau dominant, sac peu
  lisible à 1280 × 800) sont dites dans `docs/STATE.md`.
- Commit unique sur `features/godot-site-materials`, non poussé.

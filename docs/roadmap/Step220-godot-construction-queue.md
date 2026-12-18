# Step220 — Godot : file d'attente des chantiers et priorité (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16) : « vasy » après le lot
Step219, pour l'ordre de construction lisible. Branche
`features/godot-construction-queue` (empilée sur `features/godot-visible-village`,
`39cf727`), un commit, non poussé.

## Temps 1 — Plan

- **But** : le joueur voit dans quel ordre ses chantiers passent et peut
  prioriser un chantier ; la file est lue par les manœuvres, le panneau et le
  décor.
- **Règle neuve (Godot d'abord)** :
  - `Building.priority` (faux par défaut, hors snapshots d'oracle).
  - `ConstructionQueue` (`godot/domain/building/construction_queue.gd`) :
    `is_queued` (statut `underConstruction`), `ordered(state)` — chantiers
    prioritaires d'abord, puis identifiants (même ordre qu'avant sans
    priorité), `rank_of(state, id)` (1..N, 0 hors file), `size(state)`.
  - `Manoeuvres.construction_sites` rend `ConstructionQueue.ordered(state)` :
    un seul ordre pour la dotation et le panneau. Sans priorité, l'ordre et
    les oracles sont inchangés.
  - `Commands.toggle_priority(state, id)` : bascule `priority` d'un chantier ;
    refus `unknownBuilding` (inconnu) ou `notUnderConstruction` (bâtiment
    fini), sans rien modifier.
  - `InfoCopy.activity_line(state, building, reason)` : pour un chantier,
    ligne lue sur la file — « En attente d'un manœuvre (rang R sur N) » si
    `rang > Manoeuvres.manoeuvre_count(state)`, sinon « Matériaux en route
    (N ticks restants) » (trajet) ou « En construction (N ticks restants) »,
    préfixés par « Prioritaire · » si le chantier est prioritaire.
  - `BuildingView` : drapeau ambre (`SitePriorityPoles`, `SitePriorityFlags`)
    au-dessus de l'échafaudage d'un chantier prioritaire ;
    `WorldSignature` ajoute le bit de priorité pour reconstruire le décor.
  - Touche `P` (`main.gd`) : bascule la priorité du chantier sélectionné,
    écrit la confirmation (`ActionCopy.priority_line`) et rafraîchit panneau,
    décor et file. `NO_TOOL_HINT` mentionne `P`.
  - Extraction `RoadDrawing` (`godot/application/road_drawing.gd`) : le trace
    de route au glisser quitte `main.gd` (même comportement, testé seul) pour
    laisser `main.gd` sous 300 lignes.
- **Fichiers** : `godot/domain/building/construction_queue.gd` (neuf),
  `godot/application/road_drawing.gd` (neuf), `building.gd`, `manoeuvres.gd`,
  `commands.gd`, `action_copy.gd`, `info_copy.gd`, `info_panel.gd`,
  `building_view.gd`, `world_signature.gd`, `main.gd`, tests
  `construction_queue_test.gd` (neuf), `road_drawing_test.gd` (neuf),
  `info_panel_test.gd` (+1 test, lignes de chantier enrichies),
  `render_test.gd` (+1), `scene_test.gd` (+1), `run.gd`.
- **Oracles** : aucune règle portée n'a changé ; `pnpm run oracle:godot` doit
  rester à 21 fichiers sans diff.
- **Porte de sortie** : 133 tests Godot verts, oracles sans diff, 8 mutations
  attrapées, capture 1280×800 regardée, structure verte, aucun âge 2 ou 3,
  commit non poussé.
- **Limites dites** : une seule priorité (binaire), pas de glisser-déposer
  dans une liste ; la priorité ne survit pas encore à une sauvegarde (pas de
  sauvegarde) ; un chantier prioritaire passe devant mais ne prend pas deux
  manœuvres ; les tests d'oracle ne lisent pas `priority`.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) une seule source pour l'ordre
  (file lue par les manœuvres et le panneau) ; (2) garder l'ordre par
  identifiant sans priorité pour ne pas casser les oracles ; (3) une commande
  pure testable, refus sans mutation ; (4) rendre la priorité visible dans le
  panneau, dans le décor et par un drapeau ; (5) laisser `main.gd` sous
  300 lignes sans y ajouter de règles.
- Corrections avant exécution : `ConstructionQueue` unique, `toggle_priority`
  avec refus, drapeau ambre, extraction `RoadDrawing`, ligne de file exacte.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-construction-queue` depuis
  `features/godot-visible-village` (`39cf727`), dépôt propre.
- Tests de départ : `tests/run.gd` → **125 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `manoeuvres.gd`, `jobs.gd`, `activity.gd`, `info_panel.gd`,
  `info_copy.gd`, `action_copy.gd`, `toolbar.gd`, `building_view.gd`,
  `world_signature.gd`, `main.gd` (298 lignes), `info_panel_test.gd`,
  `toolbar_test.gd`, `scene_test.gd`.
- Écarts trouvés :
  - `main.gd` à 298 lignes : le trace de route (`_start_road`,
    `_add_road_cell`, `_finish_road`, `_hover_validation`) est sorti dans
    `RoadDrawing` (`application`) ;
  - `InfoCopy.activity_line` ne recevait pas l'état : signature passée à
    `(state, building, reason)` pour lire la file et la dotation ;
  - `Toolbar.ROAD` (couche `ui`) ne peut pas être cité par `application` :
    `RoadDrawing` ne connaît pas l'outil, la scène l'appelle seulement pour
    l'outil route.

## Temps 3 — Plan de correction

- `RoadDrawing.begin/add/validate/finish/cancel` sans accès à la scène ;
  `main.gd` garde l'affichage de la dalle et les messages.
- `InfoCopy._site_line` et `_ticks_rest` séparés, ligne d'attente avant les
  ticks restants.
- Split du test `info_panel_test` en `test_info_copy_site_lines` et
  `test_info_copy_operational_lines` (86 lignes → deux tests sous 60).

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; tests de départ relancés : conformes.

## Temps 5 — Exécution

- Pas 1 : `ConstructionQueue` (37 lignes) + `Building.priority`.
- Pas 2 : `Manoeuvres.construction_sites`, `Commands.toggle_priority`.
- Pas 3 : `InfoCopy`/`InfoPanel`/`ActionCopy` (lignes de file et de priorité).
- Pas 4 : `BuildingView` (drapeau), `WorldSignature` (bit de priorité).
- Pas 5 : `RoadDrawing` + `main.gd` (touche P, 285 lignes).
- Pas 6 : tests `construction_queue_test.gd` (4), `road_drawing_test.gd` (1),
  `render_test.gd` (+1), `scene_test.gd` (+1), `info_panel_test.gd` (+1 split),
  `run.gd`.
- Vérifié : `--import` code 0 ; `tests/run.gd` → **133 passés, 0 échec**,
  code 0 ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; `npx eslint
  tools/godot` → 0 ; structure verte.

## Temps 6 — Plan de correction / amélioration

- 8 mutations comportementales attrapées puis restaurées (code 1 à chaque) :
  - M1 : file sans priorité → 2 échecs ;
  - M2 : bascule sans effet → 3 échecs ;
  - M3 : manœuvres par identifiant seul → 1 échec ;
  - M4 : attente jamais dite → 1 échec ;
  - M5 : trajet jamais dit → 1 échec ;
  - M6 : drapeau absent → 1 échec ;
  - M7 : signature sans priorité → 1 échec ;
  - M8 : touche P sans effet → 1 échec.
- Capture 1280×800 regardée avec un état de démonstration temporaire non
  commité (5 chantiers posés autour du Centre, horloge 4×, captures à 0,2 s
  puis 0,8 s) :
  - image 1 : panneau « Maison — en chantier » et « Prioritaire · Matériaux en
    route (2 ticks restants) », statut « Priorite mise : Maison (rang 1 dans la
    file). », chantier sélectionné (cadre et jeton ambre) avec son drapeau
    ambre au-dessus de l'échafaudage ; les autres chantiers sont en attente
    de manœuvre ;
  - image 3 : la maison prioritaire est déjà terminée (toit rouge) alors que
    la maison du sud, cinquième de la file, est encore sous échafaudage avec
    son ouvrier.
- Limites : voir § Temps 1 ; suite possible : sauvegarde de la partie.

## Vérifié

- Tests Godot : **133 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 8 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0 ; structure verte.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — file unique lue par les manœuvres, le panneau et le
  décor, priorité commandée et visible, oracles préservés, 8 mutations
  attrapées, limites dites.

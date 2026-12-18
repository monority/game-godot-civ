# Step236 — Godot : cycle d'action « Puiser l'eau » (porteur d'eau), âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : brancher l'action 9 « Puiser l'eau » de la liste
`docs/design/age1-villager-actions.md` ; aujourd'hui la production d'eau et
les colis existent, mais le porteur n'a pas de cycle d'action. Branche
`features/godot-water-cycle` (empilée sur `features/godot-work-stock`,
`8b8da29`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : `Production.produce_water` ajoute l'eau au tick (directe pour
  un poste voisin du Centre, sinon par colis `GoodsDelivery`), sans cycle
  d'habitant. `WorkCycles` ne connaît que les postes de gisement
  (cueillette, chasse, bois, pierre). L'action 9 est marquée « Partiel ».
- **Objectif** :
  - donner un cycle au porteur d'eau d'un poste `well` ou `waterSource`
    doté, actif et pas au repos (même règle d'arrêt propre que les autres
    postes) ;
  - phases du cycle d'eau : `harvest` au poste (le porteur puise 1 récolte
    par tick, la charge grandit et un sac bleu apparaît) → `return` du poste
    au **Centre** (1 case/tick) → crédit de l'eau à l'arrivée (plafonné par
    `Storage.water_capacity`) → `to_work` du Centre au poste → nouvelle
    récolte ;
  - garder le débit utile d'avant : un voyage vaut
    `HARVEST_TICKS_PER_TRIP = 8` récoltes, le rendement par récolte
    (`WorkStock.harvest_yield`) compense le trajet poste ↔ Centre avec la
    base `Production.water_per_well(state)` (10/tick pour un puits ou une
    source), comme le lot Step235 pour les gisements ;
  - couper la loi directe `Production.produce_water` quand
    `GameState.work_cycles_take_stock` est vrai (vrai dans
    `GameOpening.build`), pour ne pas produire deux fois ; garder la loi
    intacte quand le drapeau est faux (oracles TS) ;
  - ne pas créer de cycle d'eau quand le drapeau est faux : en mode
    affichage des oracles, rien ne change ;
  - rendre le trajet visible : `WorkCycleView` part du Centre pour l'eau
    (et non du poste), sac bleu dès que la charge est non nulle.
- **Fichiers** :
  - `godot/domain/labor/work_cycles.gd` : `JOBS` ajoute `well` et
    `waterSource` (nature `water`) ; champs `Cycle.home` (case de retour :
    Centre pour l'eau, poste pour un gisement) et `Cycle.delivery` ;
    ciblage de l'eau = case du poste ; `is_working` refuse l'eau quand le
    drapeau est faux ; `_step`, `_begin_next`, `_start_travel` et
    `_harvest` suivent la case de retour.
  - `godot/domain/labor/work_stock.gd` : `harvest_yield` et `capacity`
    gèrent `water` ; `harvest_water` remplit la charge sans créditer ;
    `deliver_water` crédite l'eau au Centre (plafond) et vide la charge ;
    `unload` reste pour les gisements.
  - `godot/domain/production/production.gd` : `produce_water` sort tôt si
    `state.work_cycles_take_stock`.
  - `godot/render/work_cycle_view.gd` : trajet lu depuis `cycle.home`
    (poste ↔ ressource ou Centre ↔ poste d'eau), sac selon `cycle.kind`.
  - `godot/tests/water_cycle_test.gd` (neuf) + `godot/tests/run.gd`.
  - `docs/design/age1-villager-actions.md` (action 9 → Fait, §3),
    `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. source d'eau dotée : récolte 8 ticks, charge = `8 × rendement`, eau
     non créditée avant l'arrivée au Centre, trajet = distance poste ↔
     Centre, crédit plafonné par `Storage.water_capacity`, retour au poste,
     second voyage ;
  2. loi directe coupée avec le drapeau vrai (aucun stock, aucun colis),
     loi intacte avec le drapeau faux (même résultat qu'avant) ;
  3. poste sans main, arrêté ou au repos d'outil : cycle retiré, plus de
     livraison ;
  4. suite réelle (ouverture + gouverneur) sur 400 ticks : eau positive en
     fin de partie, audit sain, aucun `SCRIPT ERROR`.
- **Oracles** : aucune règle TS touchée ; dans les fixtures,
  `work_cycles_take_stock` reste faux, donc `produce_water` et les colis
  gardent leur loi : 21 fichiers sans diff attendus.
- **Porte de sortie** : `--import` 0 ; `tests/run.gd` vert (base 195) ;
  `pnpm run oracle:godot` 21 oracles sans diff ; `npx eslint tools/godot` 0 ;
  structure verte (≤ 300 lignes/fichier, ≤ 60 lignes/fonction) ; 4 mutations
  attrapées puis restaurées ; capture 1280 × 800 regardée (porteur d'eau
  visible avec sac bleu, barre des ressources lisible) ; fiche et
  `STATE.md` à jour ; commit unique sur `features/godot-water-cycle`, non
  poussé.
- **Limites dites** :
  - l'eau n'est créditée qu'à l'arrivée au Centre (le trajet se voit sur
    les stocks, contrairement aux gisements) ;
  - trajet en distance de Manhattan, comme les cycles de gisement ; la
    route n'accélère pas encore le porteur d'eau ;
  - un seul porteur par poste d'eau ; pas d'animation de puisage détaillée ;
  - la première livraison arrive après 8 récoltes + trajet : l'eau de
    départ (40) couvre 8 ticks à 5 habitants. Point mesuré par le test 4
    et la capture ; si la soif du début est trop forte, correction à
    écrire dans le temps 3 (par exemple un premier voyage plus court quand
    le stock est vide), sans toucher aux règles TS.
- **Questions ouvertes** : aucune bloquante. Les questions de
  `docs/design/age1-villager-actions.md` §5 restent ouvertes pour plus
  tard.

## Temps 2 — Vérification du plan

- **État git** : HEAD `8b8da29` sur `features/godot-work-stock`, arbre
  propre hors `docs/BILAN-GODOT-2026-12-17.md` (non suivi, ne pas
  committer). Branche neuve `features/godot-water-cycle` créée depuis
  `8b8da29`.
- **Tests de départ** (`timeout 240 godot --headless --path godot --script
  res://tests/run.gd`) : **195 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
- **Sources lues** : `work_cycles.gd`, `work_stock.gd`, `production.gd`,
  `goods_delivery.gd`, `gathering.gd`, `game_opening.gd`, `game_state.gd`,
  `tick.gd`, `storage.gd`, `colony_reads.gd`, `governor_score.gd`,
  `worker_view.gd`, `work_cycle_view.gd`, `work_cycles_test.gd`,
  `docs/design/age1-villager-actions.md`, fiche Step235.
- **Vérification** : le plan tient. Aucun oracle ne lit un cycle d'eau ;
  la loi TS de l'eau reste derrière le drapeau faux. Un point de vigilance
  est noté (première livraison tardive, eau de départ 40) et couvert par le
  test 4 et la capture.
- **Verdict** : OK.

## Temps 3 — Plan de correction

- **Écart 1 (eau de départ)** : la fiche disait « eau de départ (40) ».
  C'est `OpeningContent.D2_OPENING` (banc TS). Le kit réel
  `OpeningContent.START_KIT` a `water = 0`, `food = 0`, `wood = 30`,
  population 5. Sans correction, la première livraison d'eau arrive après
  8 récoltes + trajet (tick ~12). Deux tests existants attendent de l'eau
  après 8 ticks d'une partie neuve avec une source voisine :
  `tick_test.gd::test_player_flow_produces_water` et
  `water_source_test.gd::test_water_source_placement_produces_water`.
- **Écart 2 (relevé à l'exécution, test + capture)** : la première
  correction essayée était « le porteur rentre dès que la réserve d'eau est
  basse » (`eau < population`, puis `eau <= 0`). Elle livre vite mais bloque
  le débit : un voyage court de 1 récolte (13 eau, 4 ticks aller-retour)
  vaut 3,25 eau/tick, moins que la soif de 8 habitants ; la capture montrait
  `Eau 0` aux ticks 36, 39 et 42, et les tests existants échouaient encore
  au tick 8 (`eau = 0`).
- **Correction 2** (règle Godot seule, drapeau vrai ; aucune règle TS
  touchée) : pas de retour anticipé. Quand la réserve d'eau est vide au
  départ (`state.resources.water <= 0`), la charge du premier voyage vaut
  `WorkStock.URGENT_HARVEST_TICKS = 2` récoltes ; les voyages suivants
  restent pleins (`HARVEST_TICKS_PER_TRIP = 8`). Pour une source voisine
  (distance 1, rendement 13) : cycle créé tick 2, arrivée tick 3, récoltes
  ticks 4 et 5, livraison de 26 eau tick 6, voyage plein suivant. Les tests
  du tick 8 passent ; le débit plein reste 10 eau/tick, au-dessus de la
  soif maximale (8 habitants).
- **Écart 3** : néant. Le reste du plan tient.

## Temps 4 — Vérification du plan corrigé

- **Relecture** : le plan corrigé ne change que le comportement économique
  d'un cycle d'eau (drapeau vrai) ; les oracles et les tests à drapeau faux
  gardent la loi TS. Le cinquième test verrouille le premier voyage court et
  le test 4 vérifie l'eau en partie réelle.
- **Tests de départ** relancés plusieurs fois pendant l'exécution
  (`timeout 240 godot --headless --path godot --script res://tests/run.gd`) :
  **195 passés, 0 échec** au départ, code 0, 0 `SCRIPT ERROR`.
- **Verdict** : OK.

## Temps 5 — Exécution

- Pas 1 `godot/domain/labor/work_stock.gd` : `harvest_yield` gère `well` et
  `waterSource` (base `Production.water_per_well`), distance lue sur
  `cycle.home` ; `harvest_water`, `deliver_water` (plafond
  `Storage.water_capacity`), `URGENT_HARVEST_TICKS = 2` au départ réserve
  vide.
- Pas 2 `godot/domain/labor/work_cycles.gd` : `JOBS` ajoute `well` et
  `waterSource` ; champs `Cycle.home` et `Cycle.delivery` ; `is_working`
  refuse l'eau sans le drapeau ; cible = case du poste ; `_start_travel`
  suit `cycle.home` ; `_harvest_water` ; livraison au retour.
- Pas 3 `godot/domain/production/production.gd` : `produce_water` sort tôt
  si `work_cycles_take_stock`.
- Pas 4 `godot/render/work_cycle_view.gd` : trajet lu depuis `cycle.home`.
- Pas 5 `godot/tests/water_cycle_test.gd` (5 tests) + `godot/tests/run.gd`.
- Pas 6 doc : `docs/design/age1-villager-actions.md`, `docs/STATE.md`,
  cette fiche.
- **Vérifications** :
  - `godot --headless --path godot --import` : code 0, 0 `SCRIPT ERROR`.
  - `tests/run.gd` : **200 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
  - `pnpm run oracle:godot` : 21 oracles, aucun diff (`git status` sans
    fixture modifiée).
  - `npx eslint tools/godot` : code 0.
  - Structure (test vert) : `work_cycles` 254 lignes, `work_stock` 103,
    `work_cycle_view` 98, `water_cycle_test` 161 ; fonctions ≤ 60.
  - 4 mutations attrapées puis restaurées :
    1. plafond d'eau retiré (`water += charge`) → 4 échecs (dont plafond à
       640 au lieu de 600 et audit du gouverneur) ;
    2. garde du drapeau retirée dans `is_working` → 4 échecs (oracles de
       tick, cycles d'eau sans drapeau) ;
    3. coupure de la loi directe retirée → 2 échecs (eau et colis à 10) ;
    4. premier voyage court retiré → 7 échecs (tick 8, test du premier
       voyage court).
  - Sonde 400 ticks (ouverture + gouverneur) : eau 0 ticks 1–7, 26 au tick 8,
    104 au tick 18, minimum 32 après le tick 25, 584 au tick 400,
    population 8, satisfaction 100.
  - Capture 1280 × 800 regardée
    (`~/scratch/builds/nova/shots/shot-0001.png`, `shot-0003.png`,
    `shot-0005.png`, avec gouverneur actif à 4×, `main.gd` restauré après) :
    ticks 36, 39, 42, eau 64 / 144 / 120, satisfaction 100/100, pression
    0/100, sac bleu du porteur d'eau visible près de la source, barre des
    ressources lisible ; `main.gd` inchangé dans le commit.

## Temps 6 — Résultat

- L'action 9 « Puiser l'eau » est livrée : un porteur par poste d'eau fait
  `to_work` Centre → poste, `harvest` (charge qui grandit, sac bleu), `return`
  poste → Centre, crédit de l'eau plafonné à l'arrivée, puis repart ; le
  premier voyage est court (2 récoltes) quand la réserve est vide. La loi
  directe de l'eau est coupée dans l'ouverture réelle et reste intacte pour
  les oracles (21 fichiers sans diff, drapeau faux).
- Liste d'amélioration : vide pour ce lot ; limites reportées (route qui
  n'accélère pas le porteur d'eau, animation de puisage détaillée, 6 ticks de
  soif au démarrage réel) sont dites dans `docs/STATE.md`.
- Commit unique sur `features/godot-water-cycle`, non poussé.

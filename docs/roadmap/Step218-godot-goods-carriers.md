# Step218 — Godot : porteurs d'eau et de nourriture avec trajet (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Suite du lot 1 de trajet (Step217), demandée par le propriétaire
(2026-12-16) : « ok go avec pipelinie quality ». Branche
`features/godot-goods-carriers` (empilée sur `features/godot-construction-travel`,
`bc1f945`), un commit, non poussé.

## Temps 1 — Plan

- **But** : l'eau d'un puits et la nourriture d'une hutte de cueillette ou
  d'un camp de chasseurs n'entrent plus dans le stock central le tick où elles
  sont produites quand le poste est loin du Centre. Un porteur les apporte :
  elles arrivent après `Building.goods_delay_ticks` ticks de trajet.
- **Règle neuve (Godot d'abord)** :
  - `Building.goods_delay_ticks` (0 par défaut). Posé par
    `Commands.place_building` à `max(0, travel - 1)` où `travel` est
    `ConstructionTravel.travel_ticks(state, x, y)` (même règle que les
    matériaux : Manhattan à pied depuis le Centre, moitié par route reliée au
    Centre). Un poste voisin du Centre (trajet 1) a un délai 0 : livraison le
    jour même, comme avant. À 2 cases : 1 tick ; à 4 cases : 3 ticks.
  - `GoodsShipment` (nouveau) : `kind` (`water` / `food`), `amount`, `x`, `y`
    de la case du poste, `ticks_left`. `GameState.shipments` les porte.
  - `GoodsDelivery.send(state, kind, amount, building)` : dépôt direct au
    stock si le délai est 0, sinon création d'un colis.
  - `GoodsDelivery.advance_shipments(state)` appelé au début de la récolte du
    tick, avant la production : un colis neuf n'avance pas le tick de sa
    création et arrive après les ticks de trajet complets.
  - `Production.produce_water` envoie par puits (au lieu d'un total direct) ;
    `Gathering.produce_gathered_food` envoie par poste après avoir pris au sol.
    Le Centre garde sa nourriture directe (1/tick, il est le stock).
  - Le stock central reste la seule source pour boire, manger et le
    prélèvement ; l'eau et la nourriture en route ne sont donc ni bues, ni
    mangées, ni rongées par la conservation avant leur arrivée.
- **Rendu** : `WorkerView` ajoute un porteur par poste éloigné qui travaille
  (`well`, `gatheringHut`, `huntingCamp` avec `goods_delay_ticks > 0`) :
  aller-retour entre le Centre et le poste, sac bleu pour l'eau, sac vert pour
  la nourriture, sac brun pour le bois (inchangé).
- **Fichiers** : `godot/domain/production/goods_shipment.gd`,
  `goods_delivery.gd` (neufs + `.uid`), `godot/domain/building/building.gd`,
  `godot/domain/simulation/game_state.gd`, `commands.gd`, `tick.gd`,
  `godot/domain/production/production.gd`, `gathering.gd`,
  `godot/render/worker_view.gd`, tests `godot/tests/goods_delivery_test.gd`
  (neuf + `.uid`), `godot/tests/worker_view_test.gd` (+1), `run.gd`.
- **Oracles** : aucune règle d'oracle changée ; les postes des scénarios
  d'oracle sont créés par `Building.create_building` (délai 0) et `state`
  n'a aucun colis ; `pnpm run oracle:godot` doit rester à 21 fichiers sans
  diff.
- **Tests** : 5 tests de portage (poste voisin livré le jour même ; puits
  éloigné par colis jusqu'à l'arrivée ; hutte éloignée en colis de nourriture ;
  délai posé à la pose selon distance et route ; simulation : puits à 2 cases,
  tick 1 rien à boire, tick 2 10 arrivées − 1 bue = 9) + 1 test de rendu
  (porteur d'eau visible, sac bleu, marche ; aucun porteur pour un poste
  voisin). Total attendu : 121 verts.
- **Porte de sortie** : 121 tests Godot verts, oracles sans diff, 6 mutations
  attrapées, capture 1280×800 regardée, structure verte, aucun âge 2 ou 3,
  commit non poussé.
- **Limites dites** : la référence TS ne porte pas cette règle ; le délai est
  fixé à la pose (une route ajoutée après ne l'accélère pas) ; la nourriture
  en route n'est pas soumise à la conservation ; une seule charge par poste
  et par tick ; pas de file ni de capacité de porteur.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas modifier les snapshots
  d'oracle (champ `goods_delay_ticks` et colis hors snapshots) ; (2) avancer
  les colis avant la production, sinon un colis neuf part le jour même ;
  (3) garder le poste voisin identique à l'ancien comportement (délai 0) pour
  que les oracles de tick restent verts ; (4) un seul calcul de trajet partagé
  avec la construction ; (5) montrer le porteur à l'écran avec une couleur par
  marchandise.
- Corrections avant exécution : colis avancés avant production, délai 0 pour
  un voisin, `ConstructionTravel.travel_ticks` réutilisé, sac coloré par
  marchandise. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-goods-carriers` depuis
  `features/godot-construction-travel` (`bc1f945`), dépôt propre.
- Tests de départ : `tests/run.gd` → **115 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `production.gd`, `gathering.gd`, `spoilage.gd`,
  `food_grounds.gd`, `building.gd`, `commands.gd`, `tick.gd`,
  `game_state.gd`, `worker_view.gd`, `tick_test.gd` et `tick_oracle.json`
  (tous les postes de production d'oracle sont voisins du Centre : well et
  hutte à 1 case, hutte en (3,3) à 2 pas de Manhattan mais dans le carré du
  Centre ; délai 0 attendu).
- Écart trouvé : `Gathering.produce_gathered_food` totalisait toutes les
  récoltes avant un seul `add_food`, impossible à router par poste. Corrigé en
  envoyant plan par plan (`plan["building"]`).
- Écart trouvé à l'exécution : `WorkerView` nommait déjà la variable
  `_goods_trips` et la fonction `_goods_trips()` ; la fonction est devenue
  `_goods_carrier_trips()`.

## Temps 3 — Plan de correction

- `Gathering` : envoyer la récolte de chaque plan avec le bâtiment du plan.
- `WorkerView` : fonction `_goods_carrier_trips`, variable `_goods_trips`.
- Test de pose placé sur le vrai Centre de `_base_state` (4,4), pas (2,2).

## Temps 4 — Vérification du plan corrigé

- `--import` code 0, parse propre (erreur de nom corrigée), tests de départ
  relancés : conformes.

## Temps 5 — Exécution

- Pas 1 : `GoodsShipment` + champ `GameState.shipments`.
- Pas 2 : `GoodsDelivery` + `Building.goods_delay_ticks` +
  `Commands.place_building`.
- Pas 3 : `Production.produce_water`, `Gathering.produce_gathered_food`,
  `Simulation._run_harvest` (avance des colis avant la production).
- Pas 4 : `WorkerView` : porteurs d'eau et de nourriture, sac coloré.
- Pas 5 : tests `goods_delivery_test.gd` (5), `worker_view_test.gd` (+1),
  `run.gd`.
- Vérifié : `--import` code 0 ; `tests/run.gd` → **121 passés, 0 échec**,
  code 0 ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; structure verte
  (`worker_view.gd` 260 lignes, `goods_delivery.gd` 47,
  `goods_shipment.gd` 14, `goods_delivery_test.gd` 115, `main.gd` 298).

## Temps 6 — Plan de correction / amélioration

- 6 mutations comportementales attrapées puis restaurées (une première
  version de M1 provoquait une erreur de syntaxe, écartée et remplacée par
  « délai forcé à 0 ») :
  - M1 : délai forcé à 0 dans `GoodsDelivery.send` → 3 échecs ;
  - M2 : `ticks_left` ne décrémente pas → 3 échecs ;
  - M3 : `goods_delay_ticks` jamais posé à la pose → 3 échecs ;
  - M4 : la cueillette dépose directement sans colis → 1 échec ;
  - M5 : les colis ne sont jamais avancés au tick → 1 échec ;
  - M6 : `WorkerView` sans trajet de marchandises → 1 échec.
- Capture 1280×800 (`~/scratch/builds/nova/shots/shot-0001.png`) regardée avec
  un puits posé à (10,12), rendu opérationnel et doté (état temporaire non
  commité) : le puits est visible à gauche du Centre, un porteur corps cyan et
  sac bleu marche entre le puits et le dépôt ; il disparaît de la case au
  cliché suivant (passage derrière le bâti). Délai du puits à 2 cases : 1.
- Limites : voir § Temps 1 ; suite possible : ordre de construction lisible
  (file d'attente, priorité), puis sauvegarde.

## Vérifié

- Tests Godot : **121 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 6 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0 ; structure verte.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — portage réel de l'eau et de la nourriture jusqu'au
  stock, poste voisin inchangé, oracles préservés, porteur visible et coloré,
  6 mutations attrapées, limites dites. La référence TS ne porte pas la règle.

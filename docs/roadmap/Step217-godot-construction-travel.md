# Step217 — Godot : trajet des matériaux vers le chantier (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Suite du lot de rendu Step216, décidée avec le propriétaire
(2026-12-16) : « Les mécaniques comme : la construction - les transporteurs
qui se déplacent. On code d'abord les mécaniques ensuite on passera aux âges
suivants. » puis « Lot 1 avec pipeline quality ». Branche
`features/godot-construction-travel` (empilée sur `features/godot-workers-view`,
`51482ea`), un commit, non poussé.

## Temps 1 — Plan

- **But** : un chantier ne reçoit plus ses matériaux instantanément. Un
  manœuvre part du Centre de colonie et marche jusqu'au chantier. Le trajet
  remplace le tick unique de portage. Distance à pied : une case par tick.
  Routes reliées au Centre : deux cases par tick.
- **Règle neuve (Godot d'abord)** :
  - Nouveau champ `Building.travel_ticks_left` (0 par défaut).
    `Building.create_building` le laisse à 0 : les cas d'oracle existants
    gardent exactement leur comportement.
  - `Commands.place_building` calcule le trajet à la pose via
    `ConstructionTravel.travel_ticks(state, x, y)` et l'écrit dans
    `travel_ticks_left`.
  - `ConstructionTravel.travel_ticks` : 1 au minimum ; à pied, distance de
    Manhattan depuis le Centre ; par la route, plus court chemin en cases de
    route depuis une route voisine du Centre jusqu'à une route voisine du
    chantier (`depth + 2` cases, divisées par 2, arrondies au-dessus), retenu
    s'il est strictement plus court que la marche ; sans Centre posé, 1.
  - Tick, `_advance_construction` : chaque tick sous manœuvre consomme un
    tick de trajet ; tant qu'il en reste, le chantier n'avance pas. Le tick où
    le trajet tombe à 0 est aussi le tick de portage (comme avant).
  - Durée totale d'un bâtiment à 2 ticks de construction : `trajet + 1`.
    Voisin du Centre (trajet 1) : 2 ticks, inchangé. À 4 cases sans route :
    5 ticks (10 s à 1×). À 4 cases avec route droite : 3 ticks (6 s à 1×).
  - Sans manœuvre : rien ne bouge, ni trajet ni construction (règle déjà
    portée).
- **Rendu** : `WorkerView` affiche l'ouvrier en route du Centre vers le
  chantier pendant `travel_ticks_left > 0` (progression = 1 − restant/total),
  marteau au repos ; arrivé, il se place au bord du chantier et frappe.
- **Fichiers** : `godot/domain/building/construction_travel.gd` (neuf + `.uid`),
  `godot/domain/building/building.gd` (champ), `godot/domain/simulation/
  commands.gd` (pose du trajet), `godot/domain/simulation/tick.gd` (phase de
  trajet), `godot/render/worker_view.gd` (marche), tests
  `godot/tests/construction_travel_test.gd` (neuf + `.uid`),
  `godot/tests/worker_view_test.gd` (1 test de marche), `godot/tests/run.gd`.
- **Oracles** : aucune règle d'oracle changée ; `pnpm run oracle:godot` doit
  rester à 21 fichiers sans diff (le trajet vaut 0 pour les bâtiments créés
  par `create_building`, et les oracles de pose ne lisent pas le nouveau
  champ).
- **Tests** : 4 tests de trajet (durée distance et route, pose et avancement
  sous manœuvre, attente sans manœuvre et voisin inchangé, route plus courte
  à la pose) + 1 test de marche de l'ouvrier. Total attendu : 115 verts.
- **Porte de sortie** : 115 tests Godot verts, oracles sans diff, 5 mutations
  attrapées, capture 1280×800 regardée (ouvrier en route), structure verte,
  aucun âge 2 ou 3, commit non poussé.
- **Limites dites** : la référence TS ne porte pas ce trajet (mécanique
  Godot d'abord) ; la marche suit Manhattan sans contourner les obstacles ;
  la route ne compte que si elle est reliée au Centre ; vitesse fixe (1 case
  à pied, 2 sur route) ; pas de file d'attente par itinéraire.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas ajouter de champ aux
  snapshots d'oracle, sinon les oracles TS de pose cassent alors que la règle
  est neuve ; (2) le tick d'arrivée doit rester le tick de portage pour que
  les chantiers voisins du Centre gardent leurs 2 ticks ; (3) le rendu doit
  montrer la marche, pas seulement la durée ; (4) dire clairement que TS ne
  porte pas la règle.
- Corrections avant exécution : champ `travel_ticks_left` hors snapshots,
  arrivée = tick de portage, `WorkerView` en marche, limite TS écrite.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-construction-travel` depuis
  `features/godot-workers-view` (`51482ea`), dépôt propre.
- Tests de départ : `tests/run.gd` → **110 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `building.gd`, `commands.gd`, `tick.gd`,
  `placement.gd`, `construction_ticks` de tous les bâtiments d'âge 1 = 2,
  `worker_view.gd`, `cells.gd`, `road.gd`, `placement_oracle.json`
  (les poses d'oracle sont à (0,0) avec Centre à (2,2), donc à 4 cases),
  `tick_oracle.json` (seul scénario avec chantiers : voisins du Centre).
- Écart trouvé : les oracles de pose comparent `construction_ticks_left`
  juste après la pose des maisons à (0,0), loin du Centre. Mettre le trajet
  dans `construction_ticks_left` aurait cassé la parité. Le trajet vit donc
  dans un champ séparé.

## Temps 3 — Plan de correction

- Nouveau champ `travel_ticks_left`, hors snapshots ; `create_building`
  inchangé.
- Test explicite que les oracles restent verts : `tick_test.gd`,
  `commands_test.gd`, `building_test.gd` inchangés et verts après le lot.
- Capture de démonstration avec une maison à (8,12), soit 4 cases du Centre,
  état temporaire non commité.

## Temps 4 — Vérification du plan corrigé

- Relecture du plan corrigé : conforme, une seule source de calcul
  (`ConstructionTravel`), aucun snapshot touché.
- Tests de départ relancés avant exécution : **110 passés, 0 échec**.

## Temps 5 — Exécution

- Pas 1 : `construction_travel.gd` + champ `Building.travel_ticks_left`.
- Pas 2 : `Commands.place_building` + `tick.gd` (trajet puis portage).
- Pas 3 : `WorkerView` en marche (`_manned_sites`, `_place_walking_worker`).
- Pas 4 : tests neufs + suite inscrite dans `run.gd`.
- Vérifié après chaque pas : `--import` code 0, `tests/run.gd` → **115 passés,
  0 échec**, code 0 ; `pnpm run oracle:godot` → 21 oracles, aucun diff ;
  structure verte (`construction_travel.gd` 73 lignes, `worker_view.gd` 208,
  `main.gd` 298).

## Temps 6 — Plan de correction / amélioration

- 5 mutations attrapées puis restaurées :
  - M1 : trajet ignoré au tick → 1 échec (trajet toujours 4 après 3 ticks) ;
  - M2 : trajet non posé par la commande → 4 échecs ;
  - M3 : route ignorée → 2 échecs (durée par route) ;
  - M4 : route non reliée acceptée → 2 échecs (route droite à 1 tick,
    route isolée à 1) ;
  - M5 : ouvrier qui ne marche pas → 1 échec (départ au Centre, mi-trajet).
- Capture 1280×800 (`~/scratch/builds/nova/shots/shot-0001..0004.png`)
  regardée avec une maison posée à (8,12), trajet 4 ticks, état temporaire
  non commité : au départ l'ouvrier est dans le Centre (invisible, sous les
  murs), au tick 1 il est sur la case du dépôt (11,12), au tick 2 il est à
  mi-chemin (case 10) visible corps cyan et casque jaune entre le dépôt et le
  chantier. La maison reste en chantier jusqu'au tick 5.
- Limites : voir § Temps 1 ; suite possible : porteurs d'eau et de nourriture
  avec trajet réel, puis file d'attente de construction lisible.

## Vérifié

- Tests Godot : **115 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 5 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0 ; structure verte.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — règle de trajet lisible (distance + routes), parité
  des oracles préservée, ouvrier visible en marche, 5 mutations attrapées,
  limites dites. La référence TS ne porte pas la règle.

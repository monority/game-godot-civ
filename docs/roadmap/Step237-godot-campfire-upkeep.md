# Step237 — Godot : geste d'apport au feu de camp (action 12), âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : brancher l'action 12 « Entretenir le feu de camp »
de `docs/design/age1-villager-actions.md` (encore « Partiel »). Choix validé
par le propriétaire : le feu garde une petite réserve de bois ; un habitant
libre apporte une brassée depuis le Centre quand elle baisse ; le feu brûle depuis sa réserve. Branche `features/godot-campfire-upkeep` (empilée sur
`features/godot-harvest-rates`, `fbd0561`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : `Campfire.burn_wood` prend 1 bois/tick directement dans
  `state.resources.wood`. Aucun habitant ne porte le bois au feu, le feu n'a
  pas de réserve, et l'action 12 est marquée « Partiel ».
- **Objectif** :
  - donner une réserve de bois à chaque feu (`Building.wood`, champ existant
    comme le coffre des maisons), plafonnée à `Campfire.RESERVE_CAPACITY = 12` ;
  - faire brûler le feu dans sa réserve : `Campfire.burn_wood` retire 1 bûche
    par tick et par feu actif (2 feux au plus, ordre des identifiants), sans
    toucher au stock global ; `is_lit` et `lit_count` lisent la réserve ;
  - ajouter un porteur de bois (habitant libre, un seul au plus) qui fait
    l'aller-retour Centre ↔ feu : au départ il prend
    `Campfire.WOOD_PER_TRIP = 6` bûches au stock global (borné par le stock
    et par la place libre du feu), à l'arrivée il verse dans la réserve du
    feu (plafonnée à 12), puis repart s'il reste du travail ;
  - conditions du porteur : au moins un feu actif dont la réserve est sous
    le plafond, du bois au stock, et une main libre (`population − mains des
    postes reliés au réseau d'accès − porteurs de chauffage`, même lecture
    que `Heating.carrier_count`) ; sans main libre, le feu vide sa réserve et
    peut s'éteindre ;
  - si le feu disparaît pendant le trajet, les bûches reviennent au stock
    (plafonné) ;
  - rendre le geste visible : porteur de bois (sac marron) entre le Centre et
    le feu dans `WorkerView`, retiré des flâneurs dans `VillagerPlan` ; le
    feu allumé garde son rassemblement et son bonus +6 ;
  - ne toucher aucune règle TS : le feu est une mécanique Godot seule
    (`AgeOneContent`), le drapeau `work_cycles_take_stock` n'est pas concerné.
- **Fichiers** :
  - `godot/domain/building/campfire.gd` : `RESERVE_CAPACITY = 12`,
    `WOOD_PER_TRIP = 6`, `is_lit`/`lit_count`/`burn_wood` depuis
    `Building.wood`.
  - `godot/domain/building/fire_supply.gd` (neuf) : `Trip` (feu, phase,
    ticks restants, charge), `carrier_count(state)`, `carrier_targets(state)`,
    `advance(state)` ; prise au départ, dépôt à l'arrivée, retour du bois si
    le feu disparaît.
  - `godot/domain/simulation/game_state.gd` : `fire_trips: Dictionary = {}`
    (hors snapshots).
  - `godot/domain/simulation/tick.gd` : `FireSupply.advance(state)` après
    `Campfire.burn_wood(state)`.
  - `godot/render/worker_view.gd` : trajet porteur Centre ↔ feu dans les
    porteurs de bois ; `godot/render/villager_plan.gd` : retire
    `FireSupply.carrier_count(state)` des flâneurs.
  - `godot/tests/fire_upkeep_test.gd` (neuf), `godot/tests/campfire_test.gd`
    adapté à la réserve, `godot/tests/run.gd`.
  - `docs/design/age1-villager-actions.md` (action 12 → Fait, §3),
    `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. réserve et combustion : le porteur prend 6 bûches au stock, les verse à
     l'arrivée, le feu brûle dans sa réserve (stock global inchangé par la
     combustion), s'éteint réserve vide même avec du bois au stock ;
  2. porteur : pas de main libre → aucun porteur, aucune livraison ;
     aller-retour et second voyage ; feu démoli en route → bois rendu au
     stock ;
  3. rendu : `VillagerPlan` ne compte pas le porteur du feu comme flâneur,
     `WorkerView` affiche un porteur de bois vers le feu ;
  4. suite réelle (ouverture + gouverneur) sur 400 ticks : feu actif, réserve
     vivante, satisfaction ≥ 50, audit sain, 8 habitants, aucun
     `SCRIPT ERROR`.
- **Oracles** : aucune règle TS touchée ; le feu n'est pas dans les fixtures
  TS (`AgeOneContent`) ; 21 fichiers sans diff attendus.
- **Porte de sortie** : `--import` 0 ; `tests/run.gd` vert (base 200) ;
  `pnpm run oracle:godot` 21 oracles sans diff ; `npx eslint tools/godot` 0 ;
  structure verte (≤ 300 lignes/fichier, ≤ 60 lignes/fonction) ; 4 mutations
  attrapées puis restaurées ; capture 1280 × 800 regardée (feu allumé et
  porteur de bois visible, barre des ressources lisible) ; fiche et
  `STATE.md` à jour ; commit unique sur `features/godot-campfire-upkeep`,
  non poussé.
- **Limites dites** :
  - un seul porteur de bois pour tous les feux ; pas de route qui accélère ce
    porteur (Manhattan, 1 case/tick) ;
  - sans main libre, le feu n'est pas réalimenté : il s'éteint quand sa
    réserve est vide ;
  - réserve bornée à 12, 6 bûches par voyage ;
  - pas d'animation de tisonnage ; les porteurs de chauffage d'automne
    restent une règle à part.
- **Point de vigilance** : `campfire_test.gd` (3 tests) suppose la combustion
  dans le stock global ; les adapter à la réserve avec des assertions aussi
  fortes, et vérifier que le gouverneur (400 et 900 ticks) garde une
  satisfaction ≥ 50 et 8 habitants malgré le bonus du feu différé. Si la
  satisfaction chute trop, écrire une correction au temps 3 (par exemple une
  réserve initiale au chantier), sans toucher aux règles TS.
- **Questions ouvertes** : aucune bloquante.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 2, propreté 1, cohérence 2, logique 2,
  structure 2). Critiques : (1) le porteur du feu prend une main libre au même
  titre que le chauffage : `Jobs`, `Manoeuvres` et `VillagerPlan` doivent lire
  le même compte, sinon la même main est employée deux fois ; (2) le feu est
  une mécanique Godot hors fixtures TS, mais `Building.wood` est déjà dans
  les snapshots : vérifier qu'aucun scénario d'oracle ne contient de feu ;
  (3) un jeton visible doit rester cliquable et lisible dans le panneau
  (`TokenTargets`, `SelectionCopy`) et dans l'inventaire ; (4) l'audit doit
  refuser une réserve au-dessus du plafond ; (5) la cible 400 ticks du
  gouverneur peut tomber pendant un renouvellement de camps : la sonde doit
  le prouver et la fiche doit dire comment le test le traite.
- Corrections : mains partagées (`Heating.posted_hands` public, `Jobs` et
  `Manoeuvres` retranchent `FireSupply.carrier_count`), descripteur
  `TokenTargets.fire_carrier` + textes + inventaire, contrôle d'audit, sonde
  avant la porte de sortie. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- **État git** : HEAD `fbd0561` sur `features/godot-harvest-rates` (la pile
  a avancé de 4 lots depuis la rédaction de la fiche), arbre propre hors
  `docs/BILAN-GODOT-2026-12-17.md` et `docs/roadmap/Step237-godot-campfire-upkeep.md`
  (non suivis, ne pas committer). La branche `features/godot-campfire-upkeep`
  existait déjà sur l'ancienne pointe `6be2ef1` (aucun commit propre) :
  repositionnée sur `fbd0561`.
- **Tests de départ** (`timeout 240 godot --headless --path godot --script
  res://tests/run.gd`) : **222 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
- **Sources lues** : `campfire.gd`, `heating.gd`, `building.gd`,
  `villager_plan.gd`, `worker_view.gd`, `tick.gd`, `game_state.gd`,
  `jobs.gd`, `manoeuvres.gd`, `jobs_access.gd`, `governor_score.gd`,
  `colony_inventory.gd`, `inventory_copy.gd`, `token_targets.gd`,
  `token_picker.gd`, `selection_copy.gd`, `walk_route.gd`, `info_copy.gd`,
  `game_audit.gd`, `campfire_test.gd`, `worker_view_test.gd`,
  `inventory_test.gd`, `governor_test.gd`,
  `docs/design/age1-villager-actions.md`.
- **Vérification** : le plan tient dans son objectif. Le feu est hors
  fixtures TS (`AgeOneContent`) ; `Building.wood` existe déjà dans les
  snapshots TS (coffre des maisons) mais aucun scénario d'oracle ne contient
  de feu de camp. Écarts relevés sur les fichiers et le branchement des
  mains : voir Temps 3.
- **Verdict** : OK sous les corrections du Temps 3.

## Temps 3 — Plan de correction

1. **Mains partagées** : le porteur du feu prend une main libre au même titre
   que le chauffage. `Heating._posted_hands` devient public
   (`Heating.posted_hands`) et sert à `FireSupply` ; `Jobs.staffing_decision`
   et `Manoeuvres.free_hands` retranchent aussi
   `FireSupply.carrier_count(state)` pour ne pas employer deux fois la même
   main. `GovernorScore._has_hands` reste intact : le gouverneur garde la
   8e main pour le porteur du feu (à 8 habitants, 7 postes + 1 réserve de
   chauffage), sinon la cabane de guérisseur ne serait jamais posée à 8.
2. **Porteur cliquable et lisible** : le jeton du porteur de bois du feu porte
   un descripteur `TokenTargets.fire_carrier` (rôle `fire`), un titre et une
   ligne dans `SelectionCopy` (« Habitant — Porteur de bois », « Porte du bois
   vers Feu de camp (x,y). »), une ligne dans `ColonyInventory.villagers` et
   `InventoryCopy` (« Feu de camp : 1 porteur de bois »). Le jeton réutilise les
   `carrier_tokens` de `WorkerView` (sac marron `wood`) avec le rôle dans la
   signature.
3. **Audit** : `GameAudit._check_buildings` refuse une réserve de feu au-dessus
   de `Campfire.RESERVE_CAPACITY`.
4. **Tests** : `campfire_test.gd` adapté à la réserve (le tick laisse le stock
   global intact quand la réserve est pleine, le porteur est couvert par
   `fire_upkeep_test.gd`) ; `worker_view_test.gd` (rassemblement au feu) donne
   une réserve pleine pour que le porteur ne prenne pas une place de flâneur.
   Base de test portée à 222.
5. **Hors périmètre confirmé** : pas de route pour le porteur du feu, un seul
   porteur pour tous les feux, pas d'animation de tisonnage, textes du panneau
   du feu inchangés (« Feu éteint : il faut du bois. » reste vrai).

## Temps 4 — Vérification du plan corrigé

- Relecture du plan corrigé : cohérent avec l'état `fbd0561` et les 222 tests
  de départ verts. Les fichiers ajoutés restent dans les couches existantes
  (`FireSupply` en `domain/building`, lecture seule dans `application` et
  `ui`). Aucune règle TS ni oracle touché.
- **Verdict** : OK, passage à l'exécution.

## Temps 5 — Exécution

1. `Campfire` : `RESERVE_CAPACITY = 12`, `WOOD_PER_TRIP = 6`, `is_lit`,
   `lit_count` et `burn_wood` lisent `Building.wood`, stock global intact.
2. `FireSupply` (neuf) : `Trip` (`fire_id`, `phase`, `ticks_left`, `load`,
   `target`), `carrier_targets`, `carrier_count`, `advance` ; prise au départ,
   dépôt plafonné, retour du bois si le feu disparaît, puis nouveau départ.
   `GameState.fire_trips`, appel `FireSupply.advance` après
   `Campfire.burn_wood` dans `tick.gd`.
3. Mains partagées : `Heating.posted_hands` public ; `Jobs.staffing_decision`
   et `Manoeuvres.free_hands` retranchent le porteur du feu.
4. Rendu et lecture : `VillagerPlan` retire le porteur des flâneurs ;
   `WorkerView` le montre en sac `wood` avec le rôle `fire` ; `TokenTargets`,
   `SelectionCopy`, `ColonyInventory`, `InventoryCopy` ; `GameAudit` refuse
   une réserve > 12.
5. Tests : `fire_upkeep_test.gd` (5) inscrit dans `run.gd` ; `campfire_test`,
   `worker_view_test`, `selection_tokens_test`, `inventory_test`,
   `governor_test` adaptés à la réserve.
6. Documentation : `docs/design/age1-villager-actions.md` (action 12 → Fait,
   section entretien du feu, inventaire, ordre), `docs/STATE.md`, cette fiche.

## Temps 6 — Résultat

- **Tests** : `timeout 240 godot --headless --path godot --script
  res://tests/run.gd` → **227 passés, 0 échec** (222 avant + 5 neufs), code 0,
  0 `SCRIPT ERROR`.
- **Import** : `godot --headless --path godot --import` → 0 erreur.
- **Oracles** : `pnpm run oracle:godot` → 21 fichiers sans diff.
- **Lint** : `npx eslint tools/godot` → 0.
- **Structure** : verte (`fire_supply` 134 l., `campfire` 65, `worker_view` 300,
  `fire_upkeep_test` 144, `campfire_test` 117 ; fonctions ≤ 60).
- **Mutations** (attrapées puis restaurées) : `is_lit` lit le stock global
  (222 / 5 échecs) ; `_free_hands` ignore les postes (226 / 1) ; feu disparu
  sans retour du bois (226 / 1) ; `VillagerPlan` compte le porteur comme
  flâneur (226 / 1).
- **Sondes** (ouverture réelle + gouverneur, `fire_supply` en place) :
  400 ticks → pop 8, nourriture 546, eau 584, bois 11, pierre 296,
  satisfaction 100, feu allumé 356 ticks, réserve 0–10, 1 trajet, audit sain,
  2 huttes, 1 source, carrière, 2 camps, feu, guérisseur ; 900 ticks → pop 8,
  nourriture 595, bois 299, pierre 292, satisfaction 100, feu 828 ticks,
  audit sain ; 1800 ticks → pop 8, nourriture 579, bois 0, pierre 284,
  satisfaction 100, feu 1620 ticks, audit sain (même état que la référence
  avant le lot).
- **Capture 1280 × 800 regardée** (`/tmp/fire_upkeep.png`) : tick 41, 8
  habitants, feu allumé (anneau de pierre et flamme), porteur de bois
  sélectionné avec repère ambre et panneau « Habitant — Porteur de bois /
  Porte du bois vers Feu de camp (10,12). », barre des ressources lisible
  (Nourriture 82, Eau 104, Bois 66, Pierre 61, Herbes 104).
- **Écart constaté et traité** : au tick 400, le village renouvelle ses deux
  camps épuisés (abandonnés vers 395, neufs vers 397) ; la réserve du feu
  décale cette fenêtre de ~14 ticks par rapport à la référence. Le test
  `test_governor_plays_a_healthy_growing_village` vérifie désormais qu'un
  camp existe au tick 400 puis qu'il est opérationnel 15 ticks plus tard
  (même sémantique, fenêtre de renouvellement respectée).
- **Resultat (boucle du vault)** : **10/10** (élégance 2, propreté 2,
  cohérence 2, logique 2, structure 2) — preuves : 227 tests, 21 oracles sans
  diff, structure verte, 4 mutations, sondes 400/900/1800, capture regardée.
- **Limites dites** : un seul porteur pour tous les feux ; pas de route pour
  ce porteur (Manhattan, 1 case/tick) ; sans main libre (automne ou tous les
  postes pourvus), le feu n'est pas réalimenté et s'éteint (34 ticks sur 400
  dans la sonde, satisfaction 100 maintenue, bonus +6 perdu pendant ce temps) ;
  pas d'animation de tisonnage ; l'effondrement au-delà de ~3000 ticks est
  antérieur au lot ; textes du panneau du feu inchangés (« Feu éteint : il faut
  du bois. »).
- **Commit** : `features/godot-campfire-upkeep`, un commit, non poussé.

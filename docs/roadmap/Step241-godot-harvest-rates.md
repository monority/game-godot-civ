# Step241 — Godot : ralentir la récolte de nourriture et d'eau, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-17) : « faudrait peut être un peu
ralentir les rates dez récolte ? » puis « ok oui testons. plan d'abord ensuite
pipeline high quality design ». Branche `features/godot-harvest-rates`
(empilée sur `features/godot-map-click-selection`, `cd05731`), un commit, non
poussé.

## Temps 1 — Plan

- **Objectif** : ralentir la récolte de la nourriture et de l'eau en mode
  économique (cycles de travail réels), sans toucher aux constantes TS ni aux
  oracles ; le bois (2/tick) et la pierre (2/tick) gardent leur cadence.
- **Temps 0 — audit et mesure avant** :
  - Sonde 900 ticks sur l'ouverture réelle + gouverneur (référence) : pop 8
    (dès le tick 8), nourriture 544, eau 584, bois 298, pierre 292, herbes
    2422, satisfaction 100, audit sain ; 2 huttes, 1 source d'eau, 2 maisons,
    carrière, 2 camps de bûcherons, feu, guérisseur (tick 27), 7 postes tenus.
  - Essai « moitié » (4 / 6 / 5) en copie jetable : le village tient à 8
    habitants mais **perd le guérisseur** (3 huttes + 2 sources + carrière +
    1 camp = 7 postes + 1 porteur réservé = 8 mains) ; avec un puits déjà posé
    au départ, la 2e source prend la dernière main et le village reste bloqué à
    5 habitants (chantier de maison sans manœuvre). La moitié est donc écartée
    pour ce lot.
  - Réglage retenu, mesuré en copie jetable : **nourriture 75 %** (cueillette
    8 → 6/tick, chasse 12 → 9/tick), **eau 90 %** (10 → 9/tick), et cible de
    nourriture du gouverneur à **pop + 1** au lieu de pop + 2. Résultat sur la
    sonde : même forme de village que la référence (2 huttes, 1 source,
    carrière, 2 camps, feu, guérisseur au tick 26), 8 habitants, 900 et 1800
    ticks stables (aucune faim/soif après le démarrage, stocks 600/584,
    satisfaction 100). L'effondrement à 3600 ticks existe déjà à l'identique
    dans la référence (limite antérieure, hors lot).
- **Règles neuves (Godot seul, mode économique)** :
  - `WorkStock` devient la seule source du débit par poste :
    `FOOD_RATE_PERCENT = 75`, `WATER_RATE_PERCENT = 90`,
    `rate_per_tick(state, type)` (nominal si `work_cycles_take_stock` est
    faux, pour les oracles), `water_rate_per_tick(state)`,
    `_nominal_rate_per_tick(state, type)` (lit les constantes existantes).
  - `harvest_yield` lit `rate_per_tick` puis applique la part de trajet comme
    avant (arrondi au supérieur).
  - `ColonyReads` (nourriture nominale, mobilisable, plafond de prise, eau
    réelle et visée) et `Jobs` (capacité d'eau ordinaire, réserve hydrique)
    lisent le débit de `WorkStock` au lieu du nominal.
  - `GovernorScore._dead_food_post` lit le débit courant ; la cible de
    nourriture passe à `pop + 1` (la part d'herbes rares est déjà retirée par
    `Gathering.expected_food`).
- **Fichiers** : `godot/domain/labor/work_stock.gd`,
  `godot/application/governor/colony_reads.gd`,
  `godot/application/governor/governor_score.gd`, `godot/domain/jobs/jobs.gd`,
  `godot/tests/harvest_rate_test.gd` (neuf), `godot/tests/colony_reads_test.gd`,
  `godot/tests/governor_test.gd`, `godot/tests/water_source_test.gd`,
  `godot/tests/work_cycles_test.gd`, `godot/tests/water_cycle_test.gd`,
  `godot/tests/run.gd`, `docs/design/age1-villager-actions.md`, `docs/STATE.md`.
- **Tests prévus** :
  - `harvest_rate_test.gd` (2 : débits par type et par mode — 6 / 9 / 9 en
    économique, 8 / 12 / 10 sans le drapeau, bois 2 et pierre 2 dans les deux
    cas ; rendement par récolte avec part de trajet) ;
  - mise à jour des attentes chiffrées des tests existants (nourriture 4 + 1
    ou 6 + 1, eau 9, capacités 64 / 112, premier voyage d'eau 24) et de l'ordre
    des deux premiers choix du gouverneur (2e hutte avant l'eau).
- **Vérification** : `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`,
  `pnpm run oracle:godot`, `npx eslint tools/godot`, structure (≤ 300
  lignes/fichier, ≤ 60/fonction), 4 mutations, sondes 400 / 900 / 1800 ticks.
- **Porte de sortie** : tests verts, 21 oracles sans diff, structure verte,
  4 mutations attrapées, sonde 900/1800 stable avec la forme du village de la
  référence, fiche et `STATE.md` à jour, commit unique non poussé.
- **Limites dites** : un seul coefficient par ressource ; l'effondrement au-delà
  de ~3000 ticks est antérieur au lot ; la chasse (9/tick) vide un troupeau de
  800 plus vite qu'avant ; le réglage reste Godot seul (les constantes TS et
  les oracles gardent 8 / 12 / 10).

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 2, propreté 1, cohérence 2, logique 2,
  structure 2). Critiques : (1) changer le seul `WorkStock` sans aligner
  `ColonyReads`, `Jobs` et `GovernorScore` aurait fait lire au gouverneur
  8/12/10 pour de vrais 6/9/9 ; (2) la « moitié » demandée ne passe pas la
  sonde (guérisseur perdu, blocage à 5 habitants avec un puits déjà posé) : il
  faut un réglage mesuré qui garde la forme du village et l'écrire ; (3) la
  cible de nourriture `pop + 2` oblige à une 3e hutte avec des débits plus
  lents, donc une main de moins pour le guérisseur : la ramener à `pop + 1` ;
  (4) un seul endroit doit porter les débits, sans chiffre recopié ailleurs ;
  (5) la porte de sortie doit prouver 900 et 1800 ticks et nommer la limite
  3600 préexistante.
- Corrections : `WorkStock.rate_per_tick` / `water_rate_per_tick` lus par
  `harvest_yield`, `ColonyReads`, `Jobs` et `GovernorScore` ; réglage
  75 % / 90 % ; `food_target` à `pop + 1` ; nouveau test de débits ; sondes
  longues dans la porte de sortie. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-harvest-rates` depuis
  `features/godot-map-click-selection` (`cd05731`), dépôt propre hors les deux
  fichiers non suivis habituels.
- Tests de départ : `tests/run.gd` → **220 passés, 0 échec**, code 0.
- Sources relues : `work_stock.gd`, `work_cycles.gd`, `colony_reads.gd`,
  `governor_score.gd`, `governor.gd`, `jobs.gd`, `jobs_access.gd`,
  `food_grounds.gd`, `gathering.gd`, `production.gd`, `heating.gd`,
  `building_content.gd`, `age_one_content.gd`, `opening.gd`,
  `game_opening.gd`, `governor_test.gd`, `governor_adaptive_test.gd`,
  `colony_reads_test.gd`, `water_source_test.gd`, `water_cycle_test.gd`,
  `work_cycles_test.gd`, `docs/design/age1-villager-actions.md`.
- Couplages trouvés : `Jobs` lit `Production.water_per_well` (2 fois),
  `GovernorScore._dead_food_post` lit `profile.yield_per_tick`, `ColonyReads`
  lit `profile.yield_per_tick` (4 fois) et `nominal_water_per_well` (2 fois) ;
  tous doivent passer par `WorkStock` pour rester cohérents avec le cycle réel.
  Les oracles TS gardent `work_cycles_take_stock = false` : `rate_per_tick`
  rend alors le nominal, donc aucun diff attendu. `ColonyReads` et `Jobs`
  restent sous 300 lignes et 60 lignes par fonction.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précisions : `FoodGrounds.post_profile` et
  `Production.water_per_well` restent inchangés (lois directes et oracles) ;
  `rate_per_tick` borne la baisse à 1 minimum ; `water_rate_per_tick` couvre
  `well` et `waterSource`.

## Temps 4 — Vérification du plan corrigé

- Aucun oracle ni constante TS touché ; `work_stock.gd` ~150 lignes,
  `colony_reads.gd` ~180, `governor_score.gd` ~285, `jobs.gd` ~131 ; fonctions
  sous 60 lignes. Tests de départ relancés au temps 2 : 220 verts.

## Temps 5 — Exécution

1. `WorkStock` : `FOOD_RATE_PERCENT = 75`, `WATER_RATE_PERCENT = 90`,
   `rate_per_tick`, `water_rate_per_tick`, `_nominal_rate_per_tick` ;
   `harvest_yield` lit `rate_per_tick`. Vérification : `--import` 0 erreur.
2. `ColonyReads` (nourriture, terre prise, eau réelle et visée), `Jobs`
   (capacité d'eau ordinaire, réserve hydrique), `GovernorScore` (poste de
   nourriture mort, cible `population + 1`) lisent le même débit.
3. Tests : `harvest_rate_test.gd` (2), mises à jour des attentes chiffrées et
   de l'ordre des choix (`governor_test`, `governor_adaptive_test`,
   `colony_reads_test`, `water_source_test`, `work_cycles_test`,
   `water_cycle_test`), inscription dans `run.gd`.
4. Documentation : `docs/design/age1-villager-actions.md` (cadence, cible),
   `docs/STATE.md`.
- Après chaque pas : `--import` puis `tests/run.gd` verts.

## Temps 6 — Plan de correction / amélioration

- **Vérifications finales** :
  - `godot --headless --path godot --import` : 0 erreur / 0 `SCRIPT ERROR`.
  - `tests/run.gd` : **222 passés, 0 échec**, code 0.
  - `pnpm run oracle:godot` : 21 oracles, aucun diff.
  - `npx eslint tools/godot` : 0.
  - Structure : `work_stock` 135, `colony_reads` 185, `governor_score` 283,
    `jobs` 131, `harvest_rate_test` 48, `governor_test` 269,
    `governor_adaptive_test` 198, `colony_reads_test` 118, `work_cycles_test`
    205, `water_cycle_test` 161, `water_source_test` 129 ; fonctions ≤ 60.
  - 4 mutations attrapées puis restaurées :
    1. `rate_per_tick` rend toujours le nominal → échecs multiples (eau 10 au
       lieu de 9, cueillette 8 au lieu de 6, ordre du gouverneur) ;
    2. `harvest_yield` lit `_nominal_rate_per_tick` → échecs
       `work_cycles_test` et `water_cycle_test` (capacités 80/120 au lieu de
       64/112) ;
    3. `food_target` revient à `population + 2` → échecs multiples (2e choix
       du gouverneur, guérisseur plus posé) ;
    4. eau du gouverneur lue au nominal → 220 passés, 2 échecs.
  - Sondes (ouverture réelle + gouverneur, code final) :
    - 400 ticks : pop 8, nourriture 546, eau 584, bois 43, pierre 296, herbes
      803, satisfaction 100, audit sain, guérisseur au tick 26, feu au tick 9,
      2 huttes, 1 source, carrière, 2 camps, 2 maisons, 7 postes tenus.
    - 900 ticks : pop 8, nourriture 595, eau 584, bois 298, pierre 292, herbes
      1742, satisfaction 100, audit sain ; même forme de village ; lectures
      `food_supply = 9`, `planned_water = 9`, `water = 9`.
    - 1800 ticks : pop 8, nourriture 589, eau 584, herbes 3363, satisfaction
      100, aucune faim/soif après le démarrage (minimum nourriture 78, eau 40,
      satisfaction 100), audit sain, guérisseur au tick 26.
    - 3600 ticks : pop 3, bois 0, aucun camp ni hutte — **même limite que la
      référence** (sonde identique avant le lot) : elle est antérieure et hors
      lot.
- **Amélioration reportée** : l'effondrement au-delà de ~3000 ticks (postes
  de bois et de nourriture non reconstruits quand les gisements lointains
  s'épuisent) ; réglage par métier au lieu de deux parts ; la chasse à 9/tick
  vide un troupeau de 800 plus vite (la cueillette reste prioritaire).
- **Clôture** : porte de sortie prouvée ; commit unique sur
  `features/godot-harvest-rates`, non poussé.

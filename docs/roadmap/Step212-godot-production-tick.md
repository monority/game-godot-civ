# Step212 — Godot : le temps passe et les ressources bougent (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, demande du propriétaire (2026-12-16) : « il faut maintenant mettre
les moyens de production / eau / nourriture / bois et pierre ne bouge pas. Il
faut soit implémenter soit fix ». Branche `features/godot-production-tick`
(empilée sur `features/godot-resource-hud`, `ab49f74`), un commit, non poussé.

## Temps 1 — Plan

- **Problème** : aucune loi n'était appelée par une horloge. La barre des
  ressources ne bougeait qu'aux dépenses de pose ; les bâtiments de production
  restaient des chantiers sans dotation.
- **But** : brancher le tick âge 1 (portage de `stepSimulation`), avec
  **parité à l'oracle TypeScript** sur des scénarios multi-ticks, et une barre
  de temps jouable (Pause, 1×, 2×, 4×, Espace).
- **Lois portées** (âge 1, sans règle d'âge 2 ou 3) :
  - `Logistics` : rayon libre 12, -4 %/pas au-delà, plancher 60 %, 100 % sans
    dépôt actif ; BFS sur les routes depuis les voisins des dépôts.
  - `Tools` : usure seulement à partir de l'âge 3 → aucun poste au repos à
    l'âge 1 (forme conservée).
  - `Manoeuvres` : pool de mains libres borné à 4 ; un chantier sous manœuvre
    porte d'abord les matériaux (-1), puis construit à cadence doublée (-2).
  - `Production` : puits doté 10 eau/tick, Centre 1 nourriture/tick, ferme 12
    (âge 2, loi conservée), chaque colon mange et boit 1/tick ; saison maigre
    des fermes conservée.
  - `Extraction` : camp de bûcherons doté 2 bois/tick (4 voisines
    orthogonales), Centre 1 bois/tick sans main, carrière dotée 2 pierre/tick ;
    gisements drainés, jamais créés.
  - `FoodGrounds` + `Gathering` : hutte 8 nourriture/tick sur la cueillette,
    camp de chasseurs 12/tick sur le gibier, portée 2 (poids 1 à distance 1,
    0,75 à distance 2), partage par fractions entre postes, repousse 1/2 ticks
    (1/4 en hiver), gibier repousse seulement au-dessus de 25 % de sa capacité.
  - `Jobs` : dotation (nourriture, puits, puis cases), réserve hydrique
    (pression grave, verrou), loi W1 des ateliers (budget bois) ; la dotation
    écrite en fin de tick sert au tick suivant.
  - `Spoilage` : perte de 0,2 %/tick (+0,2 % en hiver), fraction portée par
    `food_spoil_carry`, rien sans habitants.
  - `Needs` (âge 1 : mangé, bu, lit), `Satisfaction` (glisse -2/+1, départ
    après 90 ticks sous 50 %, rien sans Centre ou sans habitants),
    `Population` (admission : lit libre, satisfaction ≥ 50, air ≥ 25 sauf
    village vide).
  - `Pollution` : carrière 1/tick, atelier 1/tick, parc -2/tick, qualité
    100 - pollution (admission bloquée sous 25).
  - `Simulation` : ordre exact du TS (chantiers/paliers/usure/entretien ;
    récolte ; chauffage déjà porté ; conservation, repas, boisson, plafonds ;
    satisfaction, admission, pression/crise hydriques, verrou de réserve ;
    environnement ; dotation).
- **Non porté, sans effet à l'âge 1 (justifié)** : planches et outils
  d'atelier (atelier = âge 2), factures et revenus d'argent (l'argent
  n'existe qu'à l'âge 2 et vaut 0), recherche (aucun projet d'état), événements
  (bac à sable éteints par défaut).
- **Interface** : `TimeBar` en haut à droite (« Tick N · Saison », boutons
  Pause / 1× / 2× / 4×), Espace bascule pause/reprise ; `RunClock` dans
  `application` (2 ticks/seconde à 1×, accumulateur) ; la barre des ressources
  et l'heure se rafraîchissent à chaque tick ; la vue du décor n'est
  reconstruite que si ce qu'elle affiche change (bâtiments, gisements vivants).
- **Renommage** : le module TS `environment` est porté sous `class_name
  Pollution` (`Environment` est un type natif Godot).
- **Tests** : `gen-tick-oracle.mjs` écrit `tick_oracle.json` (5 scénarios
  multi-ticks) ; `tick_test.gd` rejoue les scénarios, plus un test de jeu réel
  (pose d'un puits par `Commands` puis 8 ticks → statut opérationnel, poste
  doté, eau > 0) et le test de `RunClock` ; `toolbar_test.gd` gagne un test de
  `TimeBar` ; `run.gd` compte désormais en échec une suite qui ne se charge pas.
- **Porte de sortie** : scénarios égaux à l'oracle TS, eau/nourriture/bois/
  pierre bougent en jeu, 98 tests verts, mutations attrapées, capture regardée,
  structure verte.
- **Limites connues** : l'argent et les planches restent à 0 à l'âge 1 ;
  l'interface n'affiche pas encore la satisfaction, la pression hydrique ni la
  saison autrement que dans la barre de temps.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) tout mettre dans `main.gd` dépasserait
  300 lignes ; (2) le tick touche 15 modules, un seul gros test ne dirait pas
  où ça casse ; (3) ne pas appeler au tick les règles d'âge 2+ par accident ;
  (4) `Environment` heurte un type natif Godot.
- Corrections avant exécution : horloge extraite dans `RunClock`
  (`application`), scénarios oracle séparés (construction, extraction, hiver,
  rendement, famine), liste explicite de ce qui n'est pas appelé à l'âge 1,
  module renommé `Pollution`. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-production-tick` depuis `features/godot-resource-hud`
  (`ab49f74`), dépôt propre. Tests de départ : **94 passés, 0 échec**.
- Sources TS relues : `tick.ts`, `tick.phases.ts`, `state.ts`, `production/*`,
  `extraction.ts`, `activity.ts`, `tools.ts`, `jobs.ts`, `manoeuvres.ts`,
  `logistics.ts`, `storage/*`, `population/*`, `water.ts`, `environment.ts`,
  `economy.bills.ts`, `events.ts`, `transformation.ts`, `research.ts`,
  `content/gathering.ts`, `content/forest.ts`.
- État Godot relu : `main.gd` (237 lignes), `toolbar.gd`, `game_state.gd`,
  `deposits.gd`, `herds.gd`, `storage.gd`, `water.gd`, `rules.gd`,
  `game_opening.gd` (gisements de la carte présents : 8 bois, 6 pierre,
  22 nourritures dont 6 gibiers).

## Temps 3 — Plan de correction

- Aucun écart de périmètre : l'ouverture réelle a déjà population 5, bois 30,
  Centre et dépôt ; les prix de pose débitent le bois ; les gisements de la
  carte sont réels. Les nouveaux bâtiments créés par `Commands` naissent
  `underConstruction` avec 3 ticks de travail, ce que `_advance_construction`
  traite dès qu'un manœuvre est libre (population 5 au départ).
- Précision : `Herds.move_game_herds` et `Storage.clamp_stocks` existaient
  déjà et sont simplement appelés dans le bon ordre.

## Temps 4 — Vérification du plan corrigé

- `Production`, `Gathering`, `Extraction` dans `domain/production` ;
  `Jobs`, `Manoeuvres` dans `domain/jobs` ; `Logistics` dans
  `domain/logistics` ; `Needs`, `Satisfaction`, `Population` dans
  `domain/population` ; `Spoilage` dans `domain/storage` ; `Pollution` dans
  `domain/environment` ; `Simulation` dans `domain/simulation` ; `RunClock`
  dans `application` ; `TimeBar` dans `ui`. Aucune couche ne cite vers le haut.
  Fichiers ≤ 300 lignes, fonctions ≤ 60 lignes.

## Temps 5 — Exécution

- **E1 — Lois du tick** : `GameState` gagne `rules`, `food_spoil_carry`,
  `pollution`, `water_pressure`, `water_crisis_ticks`,
  `water_reserve_latched`, `satisfaction`, `satisfaction_palier_ticks`,
  `mecontentement_ticks`, `resting_workplaces`, `wear_enabled` ;
  `ResourceStock` gagne `add_food`, `add_water`, `add_wood`, `add_stone` ;
  `ForestContent.WOOD_REGROWTH_PER_PARK_PER_TICK` ; modules neufs listés au
  plan. Incident : `class_name Environment` refusé (nom natif Godot) → module
  renommé `Pollution` ; `run.gd` ne comptait pas une suite au script cassé →
  corrigé (`can_instantiate`, échec explicite). `--import` 0, 94 tests verts.
- **E2 — Oracle** : `tools/godot/gen-tick-oracle.mjs` écrit
  `tick_oracle.json` (5 scénarios : `village_well_and_hut_30`,
  `village_extraction_40`, `autumn_winter_heating_45`, `lumber_camp_rate_6`,
  `famine_and_thirst_departure_130`), ajouté à `oracle:godot` ; eslint 0.
  Exemples mesurés : eau 0 → 140 après 30 ticks (puits construit puis doté) ;
  après 40 ticks d'extraction : bois 10 → 45, pierre 0 → 20, eau 0 → 156,
  pollution 0 → 40 ; hiver : coffre de maison vidé, bois 15 → 0 ;
  famine : population 2 → 4 (admissions avant le seuil) puis 3 (un départ
  après 90 ticks sous 50 %), pression hydrique 100.
- **E3 — Tests** : `tick_test.gd` (scénarios à l'oracle, jeu réel par
  `Commands`, `RunClock`) ; test `TimeBar` dans `toolbar_test.gd` ;
  `run.gd` inscrit `tick_test.gd`. Vérifié : **98 passés, 0 échec**, code 0
  (les 5 scénarios oracle passent sans écart).
- **E4 — Interface** : `TimeBar` + `RunClock` + `main.gd` (284 lignes) :
  tick à chaque frame selon vitesse (2 ticks/s à 1×), barre des ressources et
  heure mises à jour à chaque tick, décor reconstruit seulement si bâtiments
  ou gisements vivants changent. Capture 1280×800 regardée : en haut à droite
  « Tick 7 · Printemps », boutons Pause, 1× (allumé), 2×, 4× ; en haut à
  gauche les cinq ressources ; le tick avance bien dans la scène réelle
  (0 → 7 pendant la capture). Aucun placement pendant la capture : la
  production en jeu est vérifiée par le test `Commands` + 8 ticks et par
  l'oracle, pas regardée à l'écran.
- **E5 — Mutations** (chacune attrapée après restauration, 1 ou 2 échecs ;
  M4 d'abord non attrapée puis attrapée après ajout du scénario
  `lumber_camp_rate_6`) :
  - M1 `Production` : eau non ajoutée → 2 échecs (oracle + puits réel) ;
  - M2 `Gathering` : gisement non drainé → oracle ;
  - M3 `Jobs` : dotation non écrite → 2 échecs (puits réel) ;
  - M4 `Extraction` : rendement du camp 2 → 3 → **non attrapée** d'abord
    (le gisement s'épuisait dans les deux cas) ; scénario court à gisement
    profond ajouté → attrapée ;
  - M5 `Simulation` : cadence doublée du chantier retirée → oracle ;
  - M6 `Spoilage` : conservation annulée → oracle ;
  - M7 `Satisfaction` : départ de mécontentement retiré → oracle ;
  - M8 `Pollution` : pollution non mise à jour → oracle ;
  - M9 `Simulation` : chauffage débranché du tick → oracle.
  Contrôles après restauration : `pnpm run oracle:godot` → 20 oracles écrits
  (dont `tick_oracle.json`), eslint 0, `--import` 0, **98 passés, 0 échec**,
  code 0. Tailles : `main.gd` 284, `toolbar.gd` 150, `time_bar.gd` 62,
  `tick.gd` 101, `gathering.gd` 182, `production.gd` 109, `jobs.gd` 131,
  `logistics.gd` 103, `tick_test.gd` 158, `gen-tick-oracle.mjs` 259.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (un module par loi, classes typées internes,
  `RunClock` séparée de la scène), propreté 2 (aucun doublon de règle, ordre du
  tick commenté, ce qui n'est pas appelé à l'âge 1 est nommé), cohérence 2
  (mêmes ordres, mêmes bornes, mêmes arrondis que le TS, vérifiés par 5
  scénarios oracle), logique 2 (gisements finis, dotation au tick suivant,
  construction sous manœuvre, hiver), structure 2 (couches respectées,
  fichiers et fonctions sous plafond, `run.gd` ne cache plus une suite cassée).
- Boucle bornée : une correction de test (scénario de rendement) et deux
  corrections d'exécution (`Pollution`, `RunClock`) ; aucun écart d'oracle.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : le temps passe dans la scène réelle, les ressources
  bougent (eau, nourriture, bois, pierre), 98 tests verts, 9 mutations
  attrapées, aucune règle d'âge 2 ou 3 appelée.
- Reporté, avec raison :
  - Satisfaction, pression hydrique, saison lisible hors barre de temps,
    raison d'inactivité d'un bâtiment : panneau d'information (lot suivant).
  - Planches, outils, ateliers, argent, recherche, événements : âge 2 ou
    étapes suivantes.
  - Dessin des ouvriers/manœuvres et des porteurs : décor, plus tard.
- Clôture : branche `features/godot-production-tick`, un commit, fiche + STATE.

## Vérifié

- `pnpm run oracle:godot` → 20 oracles écrits (dont `tick_oracle.json` neuf,
  5 scénarios multi-ticks).
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **98 passés, 0 échec**, code 0.
- Mutations locales (9) → 1 ou 2 échecs chacune (M4 après ajout du scénario
  `lumber_camp_rate_6`), puis restaurées et **98 passés**.
- Capture 1280×800 des vues réelles regardée : barre des ressources en haut à
  gauche, barre de temps en haut à droite (« Tick 7 · Printemps », Pause, 1×,
  2×, 4×), tick qui avance (0 → 7). Production en jeu vérifiée par test
  (`Commands.place_building` puits + 8 ticks), pas par capture.

# Step229 — Godot : lectures fiables du gouverneur (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Suite de l'audit de code du 17 décembre 2026 (priorité 3) :
`ColonyReads` surévaluait la nourriture et le bois, et `_has_hands` ignorait
les porteurs de chauffage. Branche `features/godot-governor-reads` (empilée
sur `features/godot-access-road`, `ad74a8c`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : le gouverneur lit des chiffres justes.
  - `food_supply_per_tick` et `food_ground_left` ne comptent plus deux fois
    la même terre quand deux postes de nourriture se chevauchent.
  - `food_supply_per_tick` et `wood_per_tick` ne comptent plus un poste
    opérationnel inactif ou non doté ; un chantier décidé compte encore
    comme prévu (un poste en construction sera doté).
  - `GovernorScore._has_hands` réserve les mains prises par les porteurs de
    chauffage (`Heating.carrier_count`), comme `Jobs.staffing_decision` et
    `Manoeuvres.free_hands`.
- **Règles neuves (Godot seul, application)** : aucune règle TS modifiée,
  aucun oracle touché. Trois lectures du gouverneur seulement :
  - `ColonyReads._counts_for_supply(state, building)` : un poste en chantier
    compte (prévu) ; un poste opérationnel compte seulement s'il travaille
    (`is_working()` : actif et doté) et n'est pas au repos faute d'outil
    (miroir de `Gathering._working_posts`).
  - `food_supply_per_tick` traite les postes dans l'ordre canonique des
    cases (comme `Gathering._post_take_plans`) et réserve la terre prise
    case par case (`_take_units`, plus proche d'abord, plafonné au rendement
    nominal). Une terre partagée n'est comptée qu'une fois.
  - `food_ground_left` fait l'union des cases atteignables de même nature
    que chaque poste décidé (chantiers compris) : chaque gisement une fois.
  - `wood_per_tick` garde `wood_camp_has_wood` (gisement voisin encore
    fourni) et ajoute `_counts_for_supply`.
  - `_has_hands` : `planned + capacity + Heating.carrier_count(state) <=
    population`.
- **Fichiers** : `godot/application/governor/colony_reads.gd`,
  `godot/application/governor/governor_score.gd` ; tests
  `godot/tests/colony_reads_test.gd` (neuf), `godot/tests/run.gd` ; fiche et
  `docs/STATE.md`.
- **Tests prévus** :
  - Deux huttes sur la même terre : `food_ground_left` compte la terre une
    fois, `food_supply_per_tick` la donne au premier poste seulement ; terre
    abondante : chaque poste garde son rendement nominal.
  - Poste opérationnel non doté ou inactif : nourriture et bois à zéro ; le
    même poste doté et actif compte ; un chantier compte comme prévu.
  - Porteurs de chauffage : en automne, avec une maison à coffre vide et des
    mains tout juste suffisantes, le gouverneur ne pose plus de poste ; hors
    automne, il le pose.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (175), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0,
  structure verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations
  attrapées puis restaurées, longues sondes 400/900 ticks vertes, fiche
  complétée (temps 2–6), ligne `STATE.md`, commit unique non poussé.
  Aucune capture : pas de changement d'interface.
- **Limites dites** : la réservation de terre du gouverneur est une lecture
  déterministe (plus proche d'abord) et non le tirage pondéré exact de
  `Gathering` : le total est une borne haute prudente, la production réelle
  reste la loi du domaine ; un poste en chantier compte comme prévu même
  s'il n'est pas encore doté ; pas de sauvegarde.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas modifier les règles TS ni
  les oracles, et ne pas casser les tests existants qui attendent qu'un
  chantier compte (`food_supply_per_tick == 7`, `wood_per_tick == 2`) ;
  (2) le partage de terre ne doit pas dépendre de l'ordre d'itération d'un
  dictionnaire : trier les postes par case comme `Gathering` ; (3) une terre
  partagée ne peut pas donner son rendement complet à deux postes : réserver
  case par case, plafonné au rendement ; (4) `_has_hands` doit réserver les
  porteurs de chauffage comme `Jobs.staffing_decision`, sinon un poste posé
  en automne prend la main d'un porteur ; (5) couvrir les trois défauts par
  des tests dédiés dans une suite neuve plutôt que d'allonger
  `governor_test.gd` (269 lignes).
- Corrections : `_counts_for_supply` (chantier prévu, opérationnel au
  travail seulement), tri canonique + `_take_units` avec réservation par
  case, union des gisements dans `food_ground_left`, `wood_per_tick`
  filtré, `_has_hands` avec `Heating.carrier_count`, suite
  `colony_reads_test.gd` (3 tests). Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-governor-reads` depuis `features/godot-access-road`
  (`ad74a8c`), arbre de travail propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **172 passés, 0 échec**, code 0 (sortie
  du même jour sur le même `HEAD`, aucun code modifié depuis).
- Oracles de départ : 21 fichiers, aucun diff (`pnpm run oracle:godot`).
- Source lue :
  - `ColonyReads.food_supply_per_tick` somme chaque poste sans état
    (`mini(rendement, ground_in_reach)`) : deux huttes qui se chevauchent
    comptent deux fois la même terre, un poste non doté ou inactif compte
    comme producteur.
  - `ColonyReads.food_ground_left` additionne `ground_in_reach` par poste :
    même double compte sur la terre partagée.
  - `ColonyReads.wood_per_tick` appelle `wood_camp_has_wood` seul : un camp
    opérationnel non doté ou inactif compte 2.
  - `GovernorScore._has_hands` compare `planned + capacity` à
    `state.population`, alors que `Jobs.staffing_decision` retire
    `Heating.carrier_count(state)` des mains disponibles.
  - `Gathering._working_posts` exige `is_active()`, `staffed` et pas de
    repos d'outil ; `_post_take_plans` réserve la terre par case dans
    l'ordre des cases.
- Écarts trouvés :
  - `test_reads_follow_the_colony` attend `food_supply_per_tick == 7` juste
    après la pose d'une hutte (chantier) : un poste en chantier doit rester
    compté comme prévu ;
  - `test_governor_abandons_dead_lumber_camp_and_seeks_wood` attend
    `wood_per_tick == 2` après la pose d'un nouveau camp (chantier) : même
    règle pour le bois ;
  - les tests `governor_adaptive_test` posent parfois un poste opérationnel
    sans `step_simulation` (donc non doté) : vérifier que la lecture neuve
    ne change pas les décisions attendues (abandon d'un poste mort, nouvelle
    pose).

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précision : `_counts_for_supply` rend vrai pour un
  statut autre qu'opérationnel (chantier prévu), sinon exige
  `is_working()` et pas de repos d'outil ; `wood_camp_has_wood` garde son
  sens (gisement voisin fourni) pour `_dead_lumber_camp`.
- Tests : `colony_reads_test.gd` avec une hutte de lecture et un camp de
  lecture construits directement sur la carte réelle ; `run.gd` inscrit la
  suite ; `--import` après ajout des `.uid`.

## Temps 4 — Vérification du plan corrigé

- Relecture : aucune règle TS ni oracle modifié ; `colony_reads.gd` reste
  sous 300 lignes et chaque fonction sous 60 lignes ; ordre déterministe
  (tri par case, puis ordre canonique de `FoodGrounds.post_reach_cells`).
- Tests de départ relancés : 172 verts.

## Temps 5 — Exécution

- Pas 1 : `ColonyReads` — `_food_supply_posts` (tri canonique des cases),
  `_counts_for_supply` (chantier prévu ; opérationnel seulement s'il
  travaille et n'est pas au repos d'outil), `_take_units` (réservation par
  case, plus proche d'abord, plafonnée au rendement nominal),
  `food_supply_per_tick` (réservation + filet du Centre), `food_ground_left`
  (union des gisements), `wood_per_tick` (filtre `_counts_for_supply`).
- Pas 2 : `GovernorScore._has_hands` — ajoute
  `Heating.carrier_count(state)` aux mains indisponibles.
- Pas 3 : tests — `colony_reads_test.gd` (3 tests : terre partagée comptée
  une fois ; seul un poste au travail compte, un chantier reste prévu ;
  porteurs de chauffage), `run.gd`, `--import` (uid).
- Vérification : **175 passés, 0 échec**, code 0, aucune erreur de script
  (seule ligne `ERROR:` : « type de batiment inconnu : inconnu », attendue
  par un test). Sondes longues existantes vertes : 400 ticks (village sain)
  et 900 ticks (8 habitants, jamais sans nourriture). `pnpm run
  oracle:godot` → 21 fichiers, aucun diff ; `npx eslint tools/godot` → 0 ;
  structure verte (`colony_reads` 184 lignes, `governor_score` 247,
  `colony_reads_test` 117 ; fonctions ≤ 60 lignes).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 `_take_units` n'écrit plus la réservation → 174 passés, 1 échec
    (terre partagée : 5 attendu, 9 obtenu) ;
  - M2 `food_ground_left` n'inscrit plus `seen` → 174 passés, 1 échec
    (4 attendu, 8 obtenu ; 40 attendu, 80 obtenu) ;
  - M3 `_counts_for_supply` rend toujours vrai → 174 passés, 1 échec
    (4 vérifications : hutte/camp non dotés ou inactifs comptés) ;
  - M4 `_has_hands` retire `Heating.carrier_count` → 174 passés, 1 échec
    (poste posé alors que le porteur prend la dernière main).
- Re-vérifié après restauration : **175 passés, 0 échec**, oracles sans
  diff, eslint 0.
- Limites dites : la réservation de terre du gouverneur est une borne
  déterministe (plus proche d'abord), pas le tirage pondéré exact de
  `Gathering` ; la production réelle reste la loi du domaine. Un poste en
  chantier compte comme prévu. Pas de capture : aucun changement
  d'interface. Pas de sauvegarde.
- Note du plan : 9/10 puis 10/10 après corrections ; note du résultat :
  **10/10** (élégance 2, propreté 2, cohérence 2, logique 2, structure 2).

## Vérifié

- Tests Godot : **175 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff. `npx eslint tools/godot` : 0.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Structure verte, aucune erreur de script, aucun changement d'interface.

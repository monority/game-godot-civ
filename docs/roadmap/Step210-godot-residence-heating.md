# Step210 — Godot : maisons, porteurs et chauffage (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, décision du propriétaire (2026-12-16). Branche
`features/godot-residence-heating` (empilée sur `features/godot-camera-input`),
un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : porter les lois des maisons (`residence.ts`) et du chauffage
  au bois (`heating.ts`), plus l'accès du village dont le chauffage a besoin
  (`villageAccessCells` de `jobs.access.ts`). Ce sont les lectures que les
  métiers, la satisfaction et le tick attendent au lot suivant (Step211).
  Aucun changement visible en jeu à ce lot.
- **Décisions de conception** :
  - **Stock d'outils** : `ResourceStock` gagne `tools` et `deduct_tools`
    (comme `resource.ts`), car la facture d'entretien des maisons de palier 3
    prélève des planches ET un outil. Aucune règle d'âge 2 ou 3 n'est ajoutée.
  - `godot/domain/building/residence.gd` (`Residence`) :
    - constantes `RESIDENCE_UPKEEP_INTERVAL_TICKS = 20`,
      `RESIDENCE_UPKEEP_PLANKS_PER_HOUSE = 2`,
      `RESIDENCE_UPKEEP_TOOLS_PER_HOUSE = 1` ;
    - `residence_level_for_age(age)` : un palier par âge, borné à
      `ResidenceContent` ;
    - `write_residence_levels(state)` : chaque maison monte au palier de
      l'âge, jamais ne redescend ;
    - `housing_of(building)` : capacité du catalogue pour les autres types,
      palier de la maison pour une résidence (repli sur le catalogue si le
      palier est inconnu) ;
    - `houses_owing_upkeep(state)` : résidences actives de palier ≥ 3, triées
      par case puis identifiant (`Cells.compare_cells_with_id`) ;
    - `residence_upkeep_due(state)` : `{planks, tools}`, zéro hors des ticks
      multiples de 20 ;
    - `pay_residence_upkeep(state)` : prélève maison par maison (débits
      plafonnés à zéro), rend le nombre de maisons mal servies (planches OU
      outil incomplet compte une fois).
  - `godot/domain/jobs/jobs_access.gd` (`JobsAccess`) : `is_eligible_workplace`
    (active, capacité d'emploi > 0, voisine d'une route d'accès),
    `village_access_cells` (routes + case du Centre et son carré de 8),
    `staffing_order` (nourriture d'abord, puits ensuite, reste par case puis
    identifiant). Le reste de `jobs.ts` (dotation, logistique, manœuvres)
    reste pour Step211.
  - `godot/domain/building/heating.gd` (`Heating`, classes internes
    `DeliveryRun` et `HeatingBurn`) :
    - `house_chest_capacity(state)` : table par âge bornée aux extrémités ;
    - `heating_demand(state)` : bûches entières dues ce tick (différence de
      deux planchers sur l'horloge), zéro hors hiver ;
    - `carrier_count(state)` : zéro sans maison, hors automne, sans bois à
      livrer, population nulle ou aucune main libre ; sinon minimum entre
      `ceil(maisons / 4)`, mains libres (`population − postes reliés`) et
      `max(1, population / 6)` ;
    - `deliver_wood(state)` : porteurs × 4 bûches, maisons actives
      atteignables les plus vides d'abord (à égalité, identifiant), plafonné
      par le coffre et le stock ; rend `{carriers, delivered, houses}` ;
    - `burn_heating_wood(state)` : une bûche par demande, rotation
      `(tick + i) % maisons` dans l'ordre des identifiants ; rend
      `{houses, demand, burned, warmth}` (`warmth` nul hors saison de chauffe) ;
    - `heating_warmth(state)` : part des maisons actives avec au moins une
      bûche, ou `null` hors saison ou sans maison.
  - **Oracles** : `tools/godot/gen-residence-oracle.mjs` écrit deux fichiers
    (`residence_oracle.json` : paliers, couchages, montée de palier, entretien,
    coffres, demande, porteurs, livraison, feu, chaleur ; `jobs_access_oracle.json` :
    cases d'accès, ordre de dotation, éligibilité). Un seul générateur pour ne
    pas recopier la construction des états.
  - **Aides de test partagées** : `test_case.gd` gagne
    `building_state_from(case)` (monde, tick, âge, population, stocks dont
    outils, routes, bâtiments avec statut, actif, palier, coffre) et
    `building_state_snapshot(state)`.
- **Étapes** :
  - **E1** — `ResourceStock` (+`tools`, `deduct_tools`) ; `JobsAccess` ;
    `Residence` ; `Heating`. Critère : `--import` 0.
  - **E2** — `tools/godot/gen-residence-oracle.mjs` → `residence_oracle.json`
    et `jobs_access_oracle.json`, ajouté à `oracle:godot` ; eslint 0 ; oracles
    relus (cas d'hiver, d'automne, de rotation et de portée présents).
  - **E3** — aides dans `test_case.gd` ; suites `residence_test.gd` (4),
    `heating_test.gd` (5), `jobs_access_test.gd` (2), inscrites dans `run.gd`.
    Critère : tous verts.
  - **E4** — mutations (palier, débit d'outil, saison, rotation, portée),
    contrôles complets, fiche et STATE, commit.
- **Limites connues du plan** :
  - Pas de tick : ces lois sont portées et testées, mais pas encore appelées
    en jeu. Le temps et les chantiers arrivent à Step211/213.
  - Pas de logistique, pas de dotation des postes, pas de manœuvres
    (`jobs.ts`, `manoeuvres.ts`) ni d'outils qui s'usent (`tools.ts`).
  - `write_residence_levels` et l'entretien lisent les paliers d'âge 2/3
    comme des données de test; aucune règle d'âge 2 ou 3 n'est créée ici.
- **Porte de sortie** : tests verts, parité complète à l'oracle TS
  (`Residence`, `Heating`, `JobsAccess`), mutations attrapées, structure verte,
  aucune règle d'âge 2 ou 3 ajoutée, aucun changement de scène.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) `ResourceStock` n'a pas d'outils alors que
  l'entretien en prélève ; (2) `Heating` de TS utilise des objets `DeliveryRun`
  et `HeatingBurn` et `warmth` nullable — à typer proprement, pas en
  dictionnaire libre ; (3) `heating` exige `villageAccessCells` ; le porter
  seul imposerait de recopier `isAdjacentToCells` ; (4) deux tests recréeraient
  chacun l'état d'un cas d'oracle.
- Corrections avant exécution : ajouter `tools` et `deduct_tools` à
  `ResourceStock` ; classes internes typées `DeliveryRun` et `HeatingBurn`
  (`warmth: Variant`, `null` hors saison) ; porter `JobsAccess` en entier (78
  lignes TS, ses dépendances existent déjà) ; une seule aide
  `building_state_from` / `building_state_snapshot` dans `test_case.gd`, et un
  seul générateur pour les deux oracles. Relecture : **10/10** (élégance 2,
  propreté 2, cohérence 2, logique 2, structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Basculé sur `features/godot-residence-heating` depuis
  `features/godot-camera-input` (`299fcf0`), dépôt propre.
- Tests de départ : **82 passés, 0 échec**, code 0
  (`godot --headless --path godot --script res://tests/run.gd`).
- Sources relues : `src/domain/building/residence.ts`,
  `src/domain/building/heating.ts`, `src/domain/jobs/jobs.access.ts`,
  `src/content/residence.ts`, `src/content/heating.ts`,
  `src/content/seasons.ts`, `src/domain/season/season.ts`,
  `godot/domain/building/building.gd`, `godot/domain/resource/resource_stock.gd`,
  `godot/domain/season/season.gd`, `godot/domain/road/road.gd`,
  `godot/domain/network/network.gd`, `godot/domain/shared/cells.gd`,
  `godot/content/residence_content.gd`, `godot/content/heating_content.gd`.
- Écarts trouvés entre le plan et les sources :
  1. Les saisons Godot : printemps 0–29, été 30–59, automne 60–89, hiver
     90–119 (l'hiver est `lean` avec le taux 0,25) — les cas d'oracle
     choisissent leurs ticks en conséquence.
  2. `carrierCount` TS ne restreint PAS la cible aux maisons atteignables :
     une maison isolée peut armer un porteur qui ne livre rien
     (`deliverWood` filtre par `reachableHouses`). À pinner tel quel.
  3. `wholeLogsDue` arrondit `perTick` à 1e-6 avant les planchers — à
     conserver pour que la retenue de 1,25 bûche/tick reste exacte.
  4. `isEligibleWorkplace` TS prend un ensemble de cases déjà rassemblé ; le
     portage garde cette forme.

## Temps 3 — Plan de correction

1. `heating_demand` lit `Season.current_season(state.tick)` et applique
   `whole_logs_due` avec l'arrondi à 1e-6.
2. L'oracle construit ses états avec `createInitialState(village)` puis pose
   routes et bâtiments directement (statut, actif, palier, coffre), comme
   `building_state_from` côté Godot.
3. Les oracles comparent les états complets (7 stocks dont outils, bâtiments
   avec type, case, statut, actif, palier, coffre, routes, tick, âge,
   population) après les fonctions qui écrivent (`write_residence_levels`,
   `pay_residence_upkeep`, `deliver_wood`, `burn_heating_wood`).
4. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `Residence`, `Heating`,
  `JobsAccess` dans `domain` (citent `content`, `domain`) ; `ResourceStock`
  dans `domain` ; tests dans `tests`. Un `class_name` par fichier, fichiers
  ≤ 300 lignes, fonctions ≤ 60 lignes, aucune entrée/sortie.
- Tests de départ toujours verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `ResourceStock` gagne `tools` et `deduct_tools` ;
  `godot/domain/jobs/jobs_access.gd` (`JobsAccess` : `is_eligible_workplace`,
  `village_access_cells`, `staffing_order`) ;
  `godot/domain/building/residence.gd` (`Residence` : constantes d'entretien,
  `residence_level_for_age`, `write_residence_levels`, `housing_of`,
  `houses_owing_upkeep`, `residence_upkeep_due`, `pay_residence_upkeep`) ;
  `godot/domain/building/heating.gd` (`Heating` + classes internes
  `DeliveryRun`, `HeatingBurn` : `house_chest_capacity`, `heating_demand`,
  `carrier_count`, `deliver_wood`, `burn_heating_wood`, `heating_warmth` ;
  aides privées `_active_houses`, `_whole_logs_due`, `_active_beds`,
  `_posted_hands`, `_hauling_season`, `_has_delivery_work`,
  `_reachable_houses`). Incident corrigé : après le renommage des aides en
  privé, un appel `active_beds` restait sans tiret bas → corrigé avant tests.
- **E2** — `tools/godot/gen-residence-oracle.mjs` écrit deux fichiers :
  `residence_oracle.json` (`level_for_age` 7, `housing_of` 17,
  `write_levels_cases` 4, `upkeep_cases` 9, `chest_cases` 7,
  `demand_cases` 13, `carrier_cases` 13, `deliver_cases` 8,
  `burn_cases` 10, `warmth_cases` 6) et `jobs_access_oracle.json`
  (`access_cases` 4, `order_cases` 4, `eligible_cases` 9) ; ajouté à
  `oracle:godot`. Vérifié : `pnpm run oracle:godot` → 19 oracles écrits,
  `npx eslint tools/godot` → 0.
- **E3** — `test_case.gd` gagne `building_state_from(case)` et
  `building_state_snapshot(state)` ; suites `residence_test.gd` (4),
  `heating_test.gd` (5), `jobs_access_test.gd` (2), inscrites dans `run.gd`.
  Vérifié : `--import` 0, **93 passés, 0 échec**, code 0.
- **E4** — Mutations (toutes attrapées après correction, 1 échec chacune,
  code 1, puis restaurées) :
  - M1 `Residence` : plafond de palier retiré → `palier pour l'age 10`
    échoue (92 passés, 1 échec) ;
  - M2 `Residence` : débit d'outil retiré → `level_four_owes` échoue ;
  - M3 `Heating` : demande lue au printemps (`current_season(0)`) →
    `burn_heating_wood` et `demand` en hiver échouent ;
  - M4 `Heating` : rotation du feu retirée (`houses[index % n]`) → **non
    attrapée au premier essai** ; cause : tous les cas d'hiver avait une
    demande égale ou inférieure au nombre de maisons, donc visiter chaque
    maison une fois ne dépendait pas du tour de départ. Cas ajouté
    `rotation_wraps_on_extra_demand` (tick 92, deux maisons de palier 1 + une
    de palier 2 : demande 4 pour 3 maisons, la maison 3 est visitée deux
    fois) → mutation attrapée (92 passés, 1 échec) ;
  - M5 `Heating` : postes ignorés dans les porteurs → `posted_hands_block`
    échoue ;
  - M6 `Heating` : départage d'identifiant inversé dans la livraison →
    `sorted_by_wood_then_id_limited_stock` échoue ;
  - M7 `JobsAccess` : activité ignorée dans l'éligibilité →
    `well_under_construction` échoue.
  Contrôles complets après restauration : `pnpm run oracle:godot` (19
  oracles), `eslint` 0, `--import` 0, **93 passés, 0 échec**, code 0. Tailles :
  `residence.gd` 87 lignes, `heating.gd` 200, `jobs_access.gd` 55,
  `resource_stock.gd` 62, `residence_test.gd` 64, `heating_test.gd` 76,
  `jobs_access_test.gd` 41 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (lois pures, classes de résultat typées, aides
  privées), propreté 2 (aucun état nouveau hors `tools`, un seul générateur
  pour deux oracles, aides d'état partagées), cohérence 2 (parité TS complète,
  noms et ordres identiques, mêmes codes), logique 2 (saisons, retenue de
  1,25 bûche, portée par le réseau d'accès, cas isolé qui arme un porteur
  sans rien livrer pinné tel quel), structure 2 (couches et plafonds
  respectés).
- Boucle bornée : une seule itération de correction (cas de rotation ajouté
  après la mutation M4 non attrapée) ; le reste a passé du premier coup.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : 93 tests verts, parité complète à l'oracle TS, 7 mutations
  attrapées (dont 1 après ajout d'un cas), aucune règle d'âge 2 ou 3 ajoutée,
  aucun changement de scène.
- Reporté, avec raison :
  - `jobs.ts` (dotation, logistique, manœuvres) et `tools.ts` (repos faute
    d'outil) : Step211.
  - `production/*`, `environment`, `spoilage`, `population/*`, `heating`
    branché dans le tick : Step212 et Step213.
  - Tick, horloge et affichage : Step213.
- Clôture : branche `features/godot-residence-heating`, un commit, fiche +
  STATE mis à jour.

## Vérifié

- `pnpm run oracle:godot` → 19 oracles écrits (`residence_oracle.json` et
  `jobs_access_oracle.json` neufs).
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **93 passés, 0 échec**, code 0.
- Mutations locales (7) → 1 échec chacune, code 1, puis restaurées et
  **93 passés**.

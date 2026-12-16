# Step203 — Godot : lot `domain/water` et facture d'eau d'urgence

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md` : plan noté sur 10,
exécution pas à pas, vérification à chaque pas, boucle bornée). Un lot = une
branche (`features/godot-water`, empilée sur `features/godot-economy`) = un
commit.

## Temps 1 — Plan

- **Objectif** : porter la loi de l'eau de `src/domain/water/water.ts` et
  fermer la facture d'eau d'urgence reportée par `domain/economy`
  (`economy.bills.ts`).
- **Décisions de conception** :
  - `Water` est un `class_name` unique dans `godot/domain/water/water.gd` ;
    les fonctions lisent `Rules.water` (comme `Storage` lit `Rules.storage`),
    donc chaque difficulté garde ses valeurs (`pressure_max`,
    `pressure_gain_at_blackout`, `pressure_recovery_per_tick`,
    `crisis_max_ticks`).
  - `Water.WATER_PER_SERVED_COLONIST_PER_TICK` (valeur 1) est une constante de
    production dans l'ancien code ; elle vit dans `Water` en attendant le lot
    `production`.
  - `advanceWaterCrisis` (qui modifie l'état en TS) devient une fonction pure
    `Water.next_crisis_ticks(crisis_ticks, pressure, rules) -> int`.
  - Les constantes de référence de l'ancien code (`WATER_PRESSURE_MAX`, …) ne
    sont pas recopiées : les règles portent déjà ces valeurs. Le seuil grave
    reste calculé sur `rules.water.pressure_max` (`is_grave_pressure`).
  - `Economy.water_emergency_cost_per_tick(pressure, water_stock,
    water_production, population, rules)` et
    `Economy.pay_water_emergency(pressure, unserved, rules, resources)`
    reçoivent ce qu'ils lisent ; la projection ne lit pas la production
    elle-même (lot `production`), elle la reçoit en paramètre.
- **Étapes** (chacune avec son critère d'acceptation) :
  - **E1** — `godot/domain/water/water.gd` : `served`, `balance_per_tick`,
    `coverage`, `is_severe_shortage`, `state`, `pressure_gain`,
    `update_pressure`, `is_grave_pressure`, `emergency_cost`,
    `pressure_level`, `next_crisis_ticks`. Oracle `gen-water-oracle.mjs` +
    `water_test.gd`. Critère : tous les cas de l'oracle verts (dont un jeu de
    règles à plafond 40 et seuil grave 75 %).
  - **E2** — `Economy.water_emergency_cost_per_tick` et
    `Economy.pay_water_emergency` ; oracle `economy` enrichi de `water_cases`
    (cas sans eau, sous le seuil grave, au seuil exact, stock partiel, couvert
    par la production) et tests `economy_test.gd` étendus. Critère : tous les
    cas verts, la facture due et l'argent après paiement identiques à
    l'oracle.
  - **E3** — Vérification complète, mutation, fiche + STATE, commit. Critère :
    `pnpm run oracle:godot`, `npx eslint tools/godot`, `--import`,
    `tests/run.gd` verts, mutation attrapée, arbre propre après commit.
- **Limites connues du plan** :
  - `waterProductionPerTick` (production, outils, sécheresse) n'est pas
    porté : `Economy` reçoit la production d'eau du tick en paramètre.
  - `WATER_PER_SERVED_COLONIST_PER_TICK` vit dans `Water` jusqu'au lot
    `production`.
- **Commande** : `pnpm run oracle:godot`, `npx eslint tools/godot`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : oracle `water` écrit, oracles existants inchangés,
  tests neufs verts sans toucher aux 44 existants, mutation de
  `Water.emergency_cost` / `is_grave_pressure` attrapée, structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (logique 1,5/2, cohérence 2, structure 2,
  propreté 2, élégance 1,5). Critique : la première version reportait encore
  `water_emergency_cost_per_tick` (elle relisait la production) ; le plan
  laissait donc une partie de `economy.bills.ts` non portée alors qu'elle
  n'attend qu'un paramètre.
- Correction avant exécution : la projection est portée en E2 avec
  `water_production` en paramètre typé ; les cas d'oracle `water_cases`
  couvrent le seuil exact et le paiement borné à 0. Relecture : **10/10**
  (élégance 2, propreté 2, cohérence 2, logique 2, structure 2). Exécution
  autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-economy` (`7262ef2`) ; branche
  `features/godot-water` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **44 passés, 0 échec**, code 0.
- Source TS relue : `src/domain/water/water.ts` (184 lignes) ;
  `src/domain/economy/economy.bills.ts` lignes 77–106 ;
  `src/domain/production/production.ts` (`WATER_PER_WELL_PER_TICK = 10`,
  `WATER_PER_SERVED_COLONIST_PER_TICK = 1`, `waterProductionPerTick`).
- Écarts repérés :
  1. `water.ts` importe `WATER_PER_SERVED_COLONIST_PER_TICK` de production →
     constante portée dans `Water` jusqu'au lot `production`.
  2. `advanceWaterCrisis(state)` écrit l'état → fonction pure
     `next_crisis_ticks` qui rend la nouvelle valeur.
  3. `waterEmergencyCostPerTick(state)` lit `waterProductionPerTick(state)` →
     `Economy` reçoit `water_production` en paramètre.
  4. `water.ts` importe `GameState` pour `advanceWaterCrisis` seulement ; le
     reste ne lit que `WaterRules` (déjà porté dans `Rules.water`).
  5. `Rules.water` porte déjà `pressure_max`, `pressure_gain_at_blackout`,
     `pressure_recovery_per_tick`, `crisis_max_ticks` → aucun changement de
     `rules.gd`.

## Temps 3 — Plan de correction

1. `Water.WATER_PER_SERVED_COLONIST_PER_TICK := 1`, dit comme limite et
   déplacé vers `Production` au lot suivant.
2. `Water.next_crisis_ticks` pure, sans état.
3. `Economy.water_emergency_cost_per_tick` prend `water_production` ; l'oracle
   `economy` écrit `water_production` (calculé par l'ancien code) pour chaque
   cas d'eau.
4. Les fonctions `Water` prennent `rules: Rules` et lisent `rules.water`,
   comme `Storage` lit `rules.storage` ; les cas d'oracle portent le nom d'un
   jeu de règles (`standard` ou `short_fuse`).
5. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `water.gd` est dans `domain`
  et ne cite que `domain` (`Rules`) ; `economy.gd` cite `Water` (même couche) ;
  un `class_name` par fichier (`Water`) ; aucune entrée/sortie, aucun
  singleton, fonctions pures.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/water/water.gd` (`Water` : `served`,
  `balance_per_tick`, `coverage`, `is_severe_shortage`, `state`,
  `pressure_gain`, `update_pressure`, `is_grave_pressure`, `emergency_cost`,
  `pressure_level`, `next_crisis_ticks`),
  `tools/godot/gen-water-oracle.mjs` → `water_oracle.json` (deux jeux de règles
  `standard` et `short_fuse` ; cas colons servis, solde, couverture, état,
  gain et mise à jour de pression, bande grave, facture d'urgence, bandes,
  compteur de crise), `godot/tests/water_test.gd` (5 tests), inscrit dans
  `run.gd` et `oracle:godot`. Vérifié : oracle écrit, `eslint` 0,
  `--import` 0, **49 passés**.
- **E2** — `godot/domain/economy/economy.gd` gagne
  `water_emergency_cost_per_tick(pressure, water_stock, water_production,
  population, rules)` et `pay_water_emergency(pressure, unserved, rules,
  resources)` ; `gen-economy-oracle.mjs` écrit `water_cases` (6 cas : pas de
  soif, sous la bande grave, seuil exact 75, stock partiel + trésorerie
  pauvre, puits qui couvre, deux puits) ; `economy_test.gd` gagne
  `test_water_bill_matches_oracle` (colons servis, facture, paiement borné à
  0). Vérifié : `pnpm run oracle:godot` → dix oracles écrits, `eslint` 0,
  **50 passés, 0 échec**, code 0.
- **E3** — Vérification complète : mutation `is_grave_pressure`
  (`4p >= 3×max` → `4p >= 4×max`) → **échecs**, code 1 (bande grave 75 et 30,
  facture au seuil, trésorerie) ; restaurée → **50 passés**, code 0.
- Tailles : `water.gd` 104 lignes, `water_test.gd` 95,
  `gen-water-oracle.mjs` 165, `economy.gd` 211 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (classe `Water` courte, fonctions pures),
  propreté 2 (aucune copie, oracle partagé, commentaires français),
  cohérence 2 (`Rules.water` lu comme `Rules.storage`, noms snake_case),
  logique 2 (`domain` ne cite que `domain`, pas d'IO), structure 2
  (un `class_name` par fichier, fichiers sous 300 lignes).
- Aucun critère déjà validé ne baisse : les 44 tests d'avant restent verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Corrigé en route : une ligne de `gen-economy-oracle.mjs` calculait
  `water_served` à la main (toujours 0) au lieu d'appeler
  `water.waterServed` de l'ancien code → remplacée par l'appel TS, et le test
  Godot compare désormais `Water.served` à cette valeur d'oracle.
- Reporté, avec raison :
  - `waterProductionPerTick`, `produceWater`, `waterPerWell` → lot
    `production` ; `Economy` et les tests reçoivent la production d'eau.
  - `WATER_PER_SERVED_COLONIST_PER_TICK` vit dans `Water` ; il rejoindra
    `Production` avec son lot.
  - `Road`/`allRoadCells` → lot `road` ; événements → lot `events`.
- Clôture : branche `features/godot-water`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les dix oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **50 passés, 0 échec**, code 0.
- Mutation locale (`is_grave_pressure`) → code 1, puis restaurée et tests
  verts.
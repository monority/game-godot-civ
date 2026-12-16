# Step202 — Godot : lot `domain/economy` (revenus, impôts, entretien, factures)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md` : plan noté sur 10,
exécution pas à pas, vérification à chaque pas, boucle bornée). Un lot = une
branche (`features/godot-economy`, empilée sur `features/godot-building`) = un
commit.

## Temps 1 — Plan

- **Objectif** : porter le modèle d'argent de `src/domain/economy/economy.ts`
  et la partie sans eau de `src/domain/economy/economy.bills.ts` : impôts,
  commerce des ateliers reliés à une route, entretien, entassement, paiement.
- **Décisions de conception** :
  - `Economy` est un `class_name` unique dans `godot/domain/economy/economy.gd`
    (une seule classe, fichiers courts) ; il rend un `Economy.Revenue` typé
    (`taxes`, `commerce`) comme `Storage.Waste`.
  - Chaque fonction reçoit ce qu'elle lit en paramètres typés : `age`,
    `population`, `buildings`, `road_cells` (ensemble de clés `"x,y"`),
    `researched_techs: Array[String]`, `trade_closed: bool`, `planks_produced`.
  - La loi d'adjacence à une route est portée dans
    `godot/domain/network/network.gd` (`Network.is_adjacent_to_cells`).
  - `Progression.tech_level(researched_techs, effect)` et `has_tech` sont
    portés dans `godot/domain/progression/progression.gd` (début du module).
  - `ResourceStock` gagne `money` et `add_money(amount)` (plafond 0, jamais
    négatif).
- **Étapes** (chacune avec son critère d'acceptation) :
  - **E1** — `ResourceStock` : champ `money` + `add_money` qui borne à 0.
    Critère : oracle `economy` compare le solde après `collect_revenue`
    (`add_money` positif) et après `pay_maintenance` / `pay_crowding`
    (`add_money` négatif borné à 0).
  - **E2** — `Network.is_adjacent_to_cells` + son oracle + `network_test.gd`.
    Critère : cas de l'oracle TS verts (adjacent, diagonal, bord, ensemble
    vide).
  - **E3** — `Progression.has_tech` et `tech_level` + oracle +
    `progression_test.gd`. Critère : niveaux par effet identiques à l'oracle
    (0, 1, 2 cumulés, effet inconnu, identifiant inconnu ignoré).
  - **E4** — `Economy` : constantes, `money_exists`, `taxes_per_tick`,
    `commerce_per_workshop`, `connected_workshops`, `commerce_per_tick`,
    `maintenance_per_tick`, `operational_building_count`, `collect_revenue`,
    `crowding_cost_per_tick`, `pay_maintenance`, `pay_crowding` + oracle +
    `economy_test.gd` + entrée dans `run.gd`. Critère : tous les cas de
    l'oracle verts, les tests de départ restent verts.
  - **E5** — Vérification complète, mutation, fiche + STATE, commit. Critère :
    `pnpm run oracle:godot`, `npx eslint tools/godot`, `--import`,
    `tests/run.gd` verts, mutation attrapée, arbre propre après commit.
- **Oracle** : `gen-network-oracle.mjs`, `gen-progression-oracle.mjs`,
  `gen-economy-oracle.mjs`, ajoutés à `oracle:godot`. L'oracle `economy` porte
  des cas construits depuis l'ancien code : âge de pierre (tout à zéro), âge 2
  standard, population sous le seuil de commerce, fermeture du commerce +
  technologie, impôt de qualité des maisons, entretien à l'âge 3, trésorerie
  pauvre bornée à 0.
- **Limites connues du plan** :
  - `allRoadCells` / `Road` ne sont pas portés : `Economy` reçoit l'ensemble
    des cases de route déjà rassemblé (même contrat que `isAdjacentToCells`).
  - Les événements ne sont pas portés : `Economy` reçoit `trade_closed: bool`
    au lieu de lire `state.events`.
  - La facture d'eau d'urgence (`waterEmergencyCostPerTick`,
    `payWaterEmergency`) attend le lot `water` (elle lit `waterServed`,
    `waterProductionPerTick` et les règles d'eau).
- **Commande** : `pnpm run oracle:godot`, `npx eslint tools/godot`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : oracles `network`, `progression`, `economy` écrits ;
  46 tests verts (36 + 2 + 2 + 6) ; aucun test existant modifié ; mutation de
  `COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK` (2 → 3) attrapée ; structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (propreté 1,5/2, logique 2, structure 2,
  cohérence 2, élégance 1,5). Critique : `commerce_per_tick` et
  `collect_revenue` prennent sept et huit paramètres ; un lecteur peut se
  tromper sur l'ordre.
- Correction avant exécution : les paramètres suivent le même ordre dans
  toutes les fonctions (`age`, `population`, `buildings`, `road_cells`,
  `researched_techs`, `trade_closed`, `planks_produced`, `resources`), les
  noms sont explicites, et `crowding`/paiements sont dans la même classe avec
  une section commentée. Relecture : **10/10** (élégance 2, propreté 2,
  cohérence 2, logique 2, structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-building` (`0ce2916`) ; branche
  `features/godot-economy` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **36 passés, 0 échec**, code 0.
- Source TS relue : `src/domain/economy/economy.ts` (218 lignes) et
  `economy.bills.ts` (112 lignes). Dépendances lues : `network.ts`,
  `road.ts`, `resource.ts`, `progression.ts`, `events.ts`, `water.ts`,
  `production.ts`.
- Écarts repérés :
  1. `economy.bills.ts` importe `waterEmergencyCostPerTick` et
     `payWaterEmergency` → reportés au lot `water` (non porté), comme prévu.
  2. `countConnectedOfType` lit `state.roads` via `allRoadCells` →
     `Economy` reçoit `road_cells` en paramètre typé.
  3. `isEventActive(state, "tradeClosure")` → `Economy` reçoit
     `trade_closed: bool`.
  4. `ResourceStock` n'a ni `money` ni `add_money` → ajoutés en E1.
  5. `techLevel` lit `TECH_DEFINITIONS` (déjà porté dans `TechContent`) →
     `Progression` peut le lire sans dépendance interdite.

## Temps 3 — Plan de correction

1. `waterEmergencyCostPerTick` et `payWaterEmergency` : reportés (lot `water`),
   dits dans les limites.
2. `Economy` prend `road_cells: Dictionary` (ensemble `"x,y" -> true`) et
   `trade_closed: bool` ; les oracles écrivent les cases de route à plat
   (`road_cells: ["5,5", …]`, triées) et le booléen `trade_closed`.
3. `ResourceStock.add_money` borne à 0 (`maxi(0, money + amount)`), comme
   `Math.max(0, ...)` dans l'ancien code.
4. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `network.gd` et
  `progression.gd` et `economy.gd` restent dans `domain` ; `progression` cite
  `content` (`TechContent`), `economy` cite `domain` et `content` n'est pas
  requis ; un `class_name` par fichier (`Network`, `Progression`, `Economy`) ;
  aucune entrée/sortie, aucun singleton, fonctions pures.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/resource/resource_stock.gd` : champ `money` et
  `add_money(amount)` borne à 0. Vérifié : 36 tests restent verts.
- **E2** — `godot/domain/network/network.gd` (`Network.is_adjacent_to_cells`),
  `tools/godot/gen-network-oracle.mjs` → `network_oracle.json` (8 cas),
  `godot/tests/network_test.gd` (1 test), inscrit dans `run.gd` et dans
  `oracle:godot`. Vérifié : oracle écrit, `--import` 0, **37 passés**.
- **E3** — `godot/domain/progression/progression.gd` (`Progression.has_tech`,
  `tech_level`), `tools/godot/gen-progression-oracle.mjs` →
  `progression_oracle.json` (5 listes de technologies, 5 effets),
  `godot/tests/progression_test.gd` (2 tests), inscrits dans `run.gd` et
  `oracle:godot`. Vérifié : oracle écrit, `--import` 0, **39 passés**.
- **E4** — `godot/domain/economy/economy.gd` (`Economy`, `Economy.Revenue`),
  `tools/godot/gen-economy-oracle.mjs` → `economy_oracle.json` (7 cas : âge de
  pierre à zéro, ouverture âge 2, population basse + planches, fermeture du
  commerce + technologie, impôt de qualité des maisons, entretien âge 3,
  trésorerie pauvre bornée à 0), `godot/tests/economy_test.gd` (5 tests),
  inscrit dans `run.gd` et `oracle:godot`.
- Vérifications complètes :
  - `pnpm run oracle:godot` → les neuf oracles écrits ;
  - `npx eslint tools/godot` → 0 ;
  - `godot --headless --path godot --import` → code 0 ;
  - `godot --headless --path godot --script res://tests/run.gd` →
    **44 passés, 0 échec**, code 0 ;
  - mutation `COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK` 2 → 3 → **échecs**,
    code 1 (`test_revenue_projection_matches_oracle`, lignes affichées) ;
    restaurée → 44 passés, code 0.
- Tailles : `economy.gd` 182 lignes, `economy_test.gd` 150,
  `gen-economy-oracle.mjs` 227 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (une classe, `Revenue` typé, une section factures),
  propreté 2 (aucune copie, aides partagées, commentaires français),
  cohérence 2 (`Economy.Revenue` suit `Storage.Waste`, oracle snake_case),
  logique 2 (dépendances `domain` → `content` uniquement, aucune IO),
  structure 2 (un `class_name` par fichier, fichiers sous 300 lignes).
- Aucun critère déjà validé ne baisse : les 36 tests d'avant restent verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Écart de plan consigné : la porte annonçait 46 tests ; mesuré **44**
  (network 1 test, progression 2, economy 5 — les cas de l'oracle sont des
  boucles dans un même test, pas un test par cas). Aucune assertion retirée.
- Reporté, avec raison :
  - `waterEmergencyCostPerTick` et `payWaterEmergency` (facture d'eau
    d'urgence) → lot `water` (lisent `waterServed`, `waterProductionPerTick`
    et `WaterRules`).
  - `Road` et `allRoadCells` → lot `road` ; `Economy` reçoit l'ensemble
    `road_cells` déjà rassemblé.
  - Événements (`is_event_active`) → lot `events` ; `Economy` reçoit
    `trade_closed: bool`.
  - `ResourceStock` ne porte encore que `food`, `water`, `money`, `wood`,
    `stone`, `planks` ; les quatre autres fonctions d'ajout/retrait et les
    outils viendront avec leurs lots.
  - Le reste de `progression.ts` (jalons, portes d'âge) attend la simulation.
- Clôture : branche `features/godot-economy`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les neuf oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **44 passés, 0 échec**, code 0.
- Mutation locale (`COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK` 2 → 3) → code 1,
  puis restaurée et tests verts.
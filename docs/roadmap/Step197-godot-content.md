# Step197 — Godot : lot `content` (catalogues et constantes)

Deuxième passage de la pipeline (`docs/godot/PIPELINE.md`), sur le premier lot
de la phase 1 : la couche `content`, portée de `src/content/*.ts`. Un lot =
une branche (`features/godot-content`) = un commit.

## Temps 1 — Plan

- **Objectif** : porter 15 des 16 fichiers de `src/content/*.ts` vers
  `godot/content/`, avec un oracle TypeScript → JSON qui compare chaque
  catalogue et chaque constante à l'ancien code.
- **Nommage** (décision du lot) : un fichier `godot/content/<sujet>_content.gd`,
  `class_name <Sujet>Content` (suffixe `Content` pour ne jamais heurter un futur
  `class_name` de `domain/`, par exemple `World` ou `Residence`). Les clés des
  dictionnaires sont en snake_case (`display_name`, `wood_cost`,
  `required_age`, `requires_tech`), comme le veut la convention Godot.
- **Fichiers portés** (un fichier = une responsabilité) :
  - `building_content.gd` (`BuildingContent`) : catalogue des 13 bâtiments
    (dépôts compris : en GDScript la taille tient sous 300 lignes, la coupure
    `depots.ts` de l'ancien code n'a plus de raison) + `requiring_tech`.
  - `price_content.gd` (`PriceContent`) : `building_material_cost`,
    `building_stone_cost`, tables des âges 2.
  - `tech_content.gd` (`TechContent`) : les 9 technologies.
  - `progression_content.gd` (`ProgressionContent`) : `STARTING_AGE`,
    `AGE_NAMES`, `AGE_MILESTONES` (clés texte `"1"`, `"2"`, `"3"`), `max_age`.
  - `residence_content.gd` (`ResidenceContent`) : `LEVELS`, `STARTING_LEVEL`,
    `max_level`, `level_definition`.
  - `research_content.gd` (`ResearchContent`), `conservation_content.gd`
    (`ConservationContent`), `heating_content.gd` (`HeatingContent`),
    `road_content.gd` (`RoadContent`, `money_cost_per_cell(age)`),
    `water_content.gd` (`WaterContent`, `pressure_level_label`),
    `season_content.gd` (`SeasonContent`), `gathering_content.gd`
    (`GatheringContent`), `opening_content.gd` (`OpeningContent`),
    `world_content.gd` (`WorldContent`).
- **Champs explicites** : les champs optionnels de l'ancien code reçoivent leur
  valeur par défaut dans le texte (`required_age = 1`, `requires_tech = ""`,
  `requires = ""`, `shipped = true`, `building_type = ""`, `resource = ""`,
  `ticks = 0`), et l'oracle applique la même valeur par défaut. Une
  comparaison de dictionnaires entiers attrape alors aussi un champ oublié.
- **Reporté** : `src/content/difficulties.ts` n'est pas porté ici. Il compose
  les `Rules` de la difficulté `standard` à partir de constantes qui vivent
  encore dans `domain/` (stockage, satisfaction, besoins, eau) — et la couche
  `content` n'a pas le droit de citer `domain`. Il part au lot `domain/rules`,
  avec la décision sur le lieu de ces constantes.
- **Oracle** : `tools/godot/gen-content-oracle.mjs` (Vite SSR) écrit
  `godot/tests/fixtures/content_oracle.json` : catalogues normalisés en
  snake_case, prix par âge (1 à 3) pour les 13 types, `requiring_tech` par
  technologie, noms d'âges, jalons, niveaux de résidence (dont les niveaux
  absents → `null`), libellés d'eau, coût de route par âge, constantes, carte
  livrée. Les flottants restent des nombres JSON (essai ci-dessous : `0.002`,
  `0.6`, `0.25` se relisent exactement dans Godot).
- **Tests** : `godot/tests/content_test.gd`, inscrit dans `tests/run.gd` :
  8 tests de comparaison à l'oracle prévus (9 livrés : un test trop long a été
  découpé, voir Temps 5) : bâtiments, prix, `requiring_tech`, technologies,
  progression, résidence, constantes, eau + carte.
- **Commande** : `godot --headless --path godot --script res://tests/run.gd` et
  `node tools/godot/gen-content-oracle.mjs`.
- **Porte de sortie** : les 13 tests existants restent verts, les 8 nouveaux
  passent, le test de structure reste vert (≤ 300 lignes, ≤ 60 lignes par
  fonction, aucun import ascendant).

## Temps 2 — Vérification du plan

- Dépôt propre, branche `features/godot-content` créée depuis
  `features/godot-architecture` (`3763d26`).
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **13 passés, 0 échec**, code 0.
- Vite SSR charge les modules de `src/content/` :
  `buildings` 13 types, `techs` 9 technologies, `maxAge` 3, saisons
  `spring:0,summer:0,autumn:0,winter:0.25`, carte `nova-default 24 22`
  (22 terrains de nourriture = 16 cueillettes + 6 gibiers).
- Sonde JSON Godot : `0.002`, `0.6`, `0.25` relus depuis JSON sont **égaux**
  aux littéraux (`0.002 exact=true`), donc pas besoin de numérateurs entiers
  pour ces constantes.
- Écarts repérés :
  1. `difficulties.ts` cite `domain/` (valeurs) → interdit par la garde des
     couches pour un fichier de `content/`. Déjà traité au plan (reporté).
  2. `roadMoneyCostPerCell(state: { age })` prend un état en TS ; en GDScript
     on passe l'âge (`age: int`) pour garder la fonction pure et simple.
  3. `water_content` : l'ancien code renvoie `undefined` pour un niveau
     inconnu ; en GDScript `pressure_level_label` rend `""` (limite dite).

## Temps 3 — Plan de correction

1. `difficulties` : entrée « Reporté » du plan confirmée (lot `domain/rules`).
2. `road_content` : signature `money_cost_per_cell(age: int) -> int` ; oracle
   compare les âges 1 à 4.
3. `water_content` : `PRESSURE_LEVEL_LABELS.get(level, "")` ; l'oracle ne teste
   que les 5 niveaux connus ; limite écrite dans la fiche.
4. Clés JSON : les dictionnaires à clés numériques de l'ancien code
   (`AGE_NAMES`, `AGE_MILESTONES`) deviennent des clés texte en GDScript, comme
   en JSON (`"1"`, `"2"`, `"3"`), sinon la comparaison échouerait sur le type
   de clé.

## Temps 4 — Vérification du plan corrigé

- Plan conforme à `Step195-architecture-godot.md` : uniquement des fichiers
  sous `godot/content/`, aucun chemin hors `content` cité, un `class_name` par
  fichier égal au nom du fichier, aucun singleton, données en `const`
  (lecture seule) ou fonctions statiques pures.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

1. Oracle écrit et lancé : `oracle ecrit : content_oracle.json`. ESLint a
   d'abord refusé une variable inutilisée (`techIds`) : retirée.
2. Fichiers `godot/content/*.gd` écrits (15 fichiers), `content_test.gd` et
   inscription dans `tests/run.gd`. Accents des noms français corrigés avant
   le premier lancement (l'oracle compare les textes mot pour mot).
3. Premier lancement : les `class_name` neufs ne sont pas connus de Godot tant
   que le projet n'est pas réimporté. `godot --headless --path godot --import`
   lancé (code 0). Défaut de structure : une fonction de test faisait
   67 lignes (> 60) → découpée en deux tests (9 tests au lieu de 8).
4. Deuxième lancement : erreurs de clés de l'oracle. Les clés de premier niveau
   et les clés internes construites par le script étaient restées en
   camelCase, et `mapValues` ne passait pas la clé à son rappel (donc
   `requiring_tech` recevait `undefined`). Corrigé : toutes les clés de
   l'oracle en snake_case, `mapValues` passe `(valeur, clé)`, `materialCosts`/
   `stoneCosts` en propriétés explicites.
5. Troisième lancement : **22 passés, 0 échec**, code 0 (13 anciens +
   `content_test` 9).
6. Preuve que l'oracle attrape une dérive : `wood_cost = 3` passé à `4`
   (résidence et ferme) → échecs `test_building_catalog_matches_oracle` et
   `test_building_prices_match_oracle`, code 1 ; fichier restauré, tests
   relancés verts.
7. `npx eslint tools/godot/gen-content-oracle.mjs` → 0. Script npm
   `oracle:godot` lance les deux oracles ; `PIPELINE.md` mis à jour.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - `src/content/difficulties.ts` → lot `domain/rules` : il compose les `Rules`
    à partir de constantes encore dans `domain/` (stockage, satisfaction,
    besoins, eau) et `content` ne peut pas citer `domain` ; la décision sur le
    lieu de ces constantes viendra avec ce lot.
  - `pressure_level_label` d'un niveau inconnu rend `""` (l'ancien code rend
    `undefined`) ; les 5 niveaux connus sont testés.
  - `price_content` et `tech_content` : les clés des tables `PLANKS_AT_AGE_2`
    et `STONE_FROM_AGE_2` sont des tableaux non typés (GDScript ne type pas
    une constante en `Array[String]` sans souci de version) ; comportement
    inchangé.
  - Relancer `pnpm run oracle:godot` si un fichier de `src/content/` change.
- Clôture : branche `features/godot-content`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` (ou les deux scripts `node tools/godot/gen-*.mjs`) →
  `oracle ecrit` pour les deux fixtures.
- `godot --headless --path godot --script res://tests/run.gd` →
  **22 passés, 0 échec**, code 0 (`content_test` 9 tests).
- `npx eslint tools/godot/gen-content-oracle.mjs` → 0.
- Mutation locale (`wood_cost` 3 → 4) → code 1, puis restaurée et tests verts.

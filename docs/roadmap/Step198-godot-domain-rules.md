# Step198 — Godot : lot `domain/rules` (règles d'une partie, difficulté)

Troisième passage de la pipeline (`docs/godot/PIPELINE.md`), sur le premier lot
de `domain` : `src/domain/rules/rules.ts` et `src/content/difficulties.ts`
reporté par le lot `content` (Step197). Un lot = une branche
(`features/godot-rules`) = un commit.

## Temps 1 — Plan

- **Objectif** : porter la forme `Rules` et la difficulté livrée `standard`
  vers `godot/`, avec un oracle TypeScript → JSON qui compare chaque nombre à
  l'ancien code.
- **Décision sur le lieu des constantes** (le point reporté par Step197) :
  en TypeScript, `difficulties.ts` vit dans `content/` et compose les
  constantes des modules de loi (`storage.ts`, `satisfaction.ts`, `needs.ts`,
  `water.ts`). En Godot, `content` ne peut pas citer `domain`. Les valeurs
  livrées vivent donc dans `godot/domain/rules/rules.gd` (`Rules`), seul
  endroit qui les décide ; `content` ne garde que l'identité et le libellé de
  la difficulté. Quand les modules de loi seront portés, ils liront les règles
  de l'état (`state.rules`), jamais une constante de module — c'est déjà la
  règle de l'ancien code.
- **Fichiers** :
  - `godot/content/difficulty_content.gd` (`DifficultyContent`) :
    `DEFAULT_DIFFICULTY = "standard"`, `LABELS = {"standard": "Standard"}`,
    `is_id(value) -> bool`. Données pures, aucune valeur de règle.
  - `godot/domain/rules/rules.gd` (`Rules`) : les 16 constantes livrées
    (stockage 7, satisfaction 4, besoins 1, eau 4), `resolve(difficulty_id)`
    qui rend une copie neuve des règles (sous-dictionnaires copiés), `null`
    pour une difficulté inconnue (refus explicite ; l'ancien code lève).
- **Clés** : snake_case (`food_base_capacity`, `decay_per_tick`,
  `comfort_population_per_park`, `pressure_gain_at_blackout`, …), comme
  `Rules` en TypeScript.
- **Oracle** : `tools/godot/gen-rules-oracle.mjs` (Vite SSR) écrit
  `godot/tests/fixtures/rules_oracle.json` : `default_difficulty`, `labels`,
  `standard.rules` normalisé en snake_case, et les sondes `isDifficultyId`
  (`"standard"`, `"impossible"`, `42`). Ajouté à `oracle:godot` dans
  `package.json`.
- **Tests** : `godot/tests/rules_test.gd`, inscrit dans `tests/run.gd` :
  1. `resolve()` et `resolve("standard")` égaux à l'oracle ;
  2. `DEFAULT_DIFFICULTY`, `LABELS` et `is_id` égaux à l'oracle ;
  3. `resolve()` rend une copie (modifier le résultat ne change pas le
     suivant) ;
  4. difficulté inconnue : `resolve("impossible") == null`, `is_id(42)`
     faux.
- **Commande** : `node tools/godot/gen-rules-oracle.mjs`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : les 22 tests existants restent verts, les 4 nouveaux
  passent, le test de structure reste vert (≤ 300 lignes, ≤ 60 lignes par
  fonction, aucun import ascendant).

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-content` (`c4824c4`) ;
  branche `features/godot-rules` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **22 passés, 0 échec**, code 0.
- Source TS relue : `rules.ts` (70 lignes) ne porte aucune valeur ;
  `difficulties.ts` (120 lignes) compose 16 constantes (stockage 7,
  satisfaction 4, besoins 1, eau 4) et expose `DEFAULT_DIFFICULTY`,
  `isDifficultyId`, `resolveRules` (copie, lève sur identité inconnue).
- Écart repéré :
  1. `isDifficultyId(42)` : en TypeScript la valeur est `unknown` ; en
     GDScript `is_id(value: Variant)` accepte tout type et rend `false` pour
     un non-texte.
  2. `resolveRules` lève une erreur sur identité inconnue ; en GDScript
     `resolve` rend `null` (refus explicite, sans exception).

## Temps 3 — Plan de correction

1. `is_id(value: Variant) -> bool` : `value is String and LABELS.has(value)` ;
   l'oracle sonde `"standard"`, `"impossible"` et `42`.
2. `resolve(difficulty_id: String = DifficultyContent.DEFAULT_DIFFICULTY) ->
   Variant` : rend un dictionnaire neuf (copie profonde des 4 groupes) ou
   `null` si `not is_id(difficulty_id)`. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Plan conforme à `Step195-architecture-godot.md` : `content` ne cite que
  `content` ; `domain/rules/rules.gd` cite `content` (`DifficultyContent`),
  autorisé ; un `class_name` par fichier égal au nom du fichier ; aucune IO,
  aucun singleton, données en `const` ; un fichier par responsabilité.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

1. `difficulty_content.gd`, `rules.gd`, `gen-rules-oracle.mjs`, `rules_test.gd`
   écrits ; `run.gd` et `package.json` (`oracle:godot`) mis à jour.
2. `node tools/godot/gen-rules-oracle.mjs` → `oracle ecrit : rules_oracle.json`
   (`standard.food_base_capacity` 600, `material_per_large_depot` 450,
   `departure_ticks` 90, `pressure_max` 100, `crisis_max_ticks` 10).
3. `npx eslint tools/godot/gen-rules-oracle.mjs` → 0.
4. `godot --headless --path godot --import` (nouveaux `class_name` :
   `DifficultyContent`, `Rules`) → code 0.
5. `godot --headless --path godot --script res://tests/run.gd` →
   **26 passés, 0 échec**, code 0 (22 anciens + 4 `rules_test`).
6. Preuve que l'oracle attrape une dérive : `food_base_capacity` 600 → 601
   dans `rules.gd` → 3 échecs (`test_standard_rules_match_oracle` ×2,
   `test_resolve_returns_a_copy`), code 1 ; restauré, tests verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - `resolve` rend `null` pour une difficulté inconnue ; l'ancien code lève une
    erreur. Le refus est explicite et testé.
  - Les modules de loi (`storage`, `satisfaction`, `needs`, `water`) ne sont
    pas portés ; ils liront `state.rules`. Les constantes de l'ancien code
    (`BASE_FOOD_CAPACITY`, …) n'ont donc pas de copie GDScript séparée :
    `Rules` est leur seule source.
- Clôture : branche `features/godot-rules`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `node tools/godot/gen-rules-oracle.mjs` → `oracle ecrit : rules_oracle.json`.
- `npx eslint tools/godot/gen-rules-oracle.mjs` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **26 passés, 0 échec**, code 0 (`rules_test` 4 tests).
- Mutation locale (`food_base_capacity` 600 → 601) → code 1, puis restaurée et
  tests verts.

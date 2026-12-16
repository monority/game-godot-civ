# Step200 — Godot : nettoyage du portage (code typé, aides partagées)

Remarque du propriétaire (2026-12-16), citée : « il faut réécrire le code de
façon clean et structurée directement, ne copie pas directement de NOVA il faut
que tu adaptes avec intelligence et professionnel ». Ce lot ne porte aucune
règle nouvelle : il réécrit ce qui est déjà livré pour le rendre propre et
adapté à Godot. Un lot = une branche (`features/godot-clean`) = un commit.

## Temps 1 — Plan

- **Objectif** : supprimer les copies (aides de test, générateurs d'oracle) et
  remplacer l'état en dictionnaire non typé par des objets typés.
- **Ce qui est réécrit** :
  - `godot/domain/rules/rules.gd` (`Rules`) : quatre groupes typés
    (`StorageRules`, `SatisfactionRules`, `NeedsRules`, `WaterRules`) dont les
    champs portent la valeur standard ; `Rules.resolve(id)` rend un `Rules`
    neuf (groupes neufs, donc copie) ou `null` ; `to_dict()` pour la
    comparaison à l'oracle.
  - `godot/domain/resource/resource_stock.gd` (`ResourceStock`) : les cinq
    stocks lus par `Storage` (`food`, `water`, `wood`, `stone`, `planks`).
  - `godot/domain/building/building.gd` (`Building`) : objet typé (`type`,
    `status`, `active`), `is_active()`, `count_active_of_type(buildings, type)`.
  - `godot/domain/storage/storage.gd` (`Storage`) : `food_capacity(rules,
    buildings)`, `water_capacity(rules, buildings)`, `material_capacity(rules,
    buildings)`, `clamp_stocks(rules, resources, buildings) -> Waste` (objet
    typé `Storage.Waste` avec `is_empty()`). Plus d'objet d'état non typé :
    chaque fonction reçoit ce qu'elle lit, en paramètres typés.
- **Aides partagées** :
  - `godot/tests/test_case.gd` reçoit `oracle(name)` (lecture unique par
    suite), `same(actual, expected)` et `same_check(...)` ; les trois suites
    (`content`, `rules`, `storage`) les utilisent et n'en recopient plus.
  - `tools/godot/oracle.mjs` : `snake`, `normalize`, `write_oracle(name,
    oracle)`, `with_modules(run)` ; les quatre générateurs
    `gen-*-oracle.mjs` ne gardent que leurs cas et leurs appels.
- **Oracle** : même source TS. Seule forme qui change : l'oracle `storage`
  écrit les pertes avec les noms des champs de `Waste` (`food`, `water`,
  `wood`, `stone`, `planks`), et non `food_wasted`.
- **Tests** : mêmes quatre tests `rules` et quatre tests `storage`, réécrits
  avec les objets typés et les aides partagées ; aucun test `content` changé
  dans son fond.
- **Commande** : `node tools/godot/gen-rules-oracle.mjs`,
  `node tools/godot/gen-storage-oracle.mjs`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`,
  `npx eslint tools/godot/*.mjs`.
- **Porte de sortie** : les 30 tests restent verts sans assertion relâchée, le
  test de structure reste vert, aucune copie d'aide entre fichiers, un seul
  générateur d'oracle partage ses outils.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-storage` (`414982c`) ; branche
  `features/godot-clean` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **30 passés, 0 échec**, code 0.
- Copies mesurées : `_oracle` / `_same` / `_same_check` dans trois suites
  (`content_test.gd`, `rules_test.gd`, `storage_test.gd`) ; `snake` /
  `normalize` dans trois générateurs ; en-tête Vite recopié dans quatre
  générateurs.
- Écarts repérés :
  1. `Storage.Waste` change les noms des champs de sortie → l'oracle `storage`
     doit écrire `food`, `water`, … au lieu de `food_wasted`, … (sinon
     comparaison fausse).
  2. `Rules.resolve` rend un `Rules` typé : une affectation à une variable
     typée `Rules` accepte `null` (vérifié par `check`), et `to_dict()` porte
     la comparaison à l'oracle.

## Temps 3 — Plan de correction

1. `gen-storage-oracle.mjs` : `waste` mappé sur `food`, `water`, `wood`,
   `stone`, `planks` ; `_waste_dict(waste)` dans le test avec les mêmes clés.
2. `rules_test.gd` : `var resolved: Rules = Rules.resolve()` puis
   `check(resolved != null, ...)` avant `to_dict()` ; idem pour l'appel par
   identifiant.
3. Noms : `clamp_storage` devient `clamp_stocks` (objet `Storage`), et le
   test de mutation portera sur `material_per_large_depot` comme au lot
   précédent. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Plan conforme à `Step195-architecture-godot.md` : `domain` ne cite que
  `domain` et `content`, un `class_name` par fichier égal au nom du fichier
  (`rules.gd` → `Rules`, `resource_stock.gd` → `ResourceStock`,
  `building.gd` → `Building`, `storage.gd` → `Storage`), aucun singleton,
  aucune IO dans `domain`, fonctions pures.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

1. Fichiers réécrits : `rules.gd` (groupes typés), `resource_stock.gd`
   (`ResourceStock`), `building.gd` (`Building` typé), `storage.gd`
   (`Storage.clamp_stocks`, `Storage.Waste`), `test_case.gd` (aides
   partagées), les trois suites, `tools/godot/oracle.mjs` et les quatre
   générateurs.
2. Premier lancement, échecs corrigés :
   - `gen-content-oracle.mjs` : les constantes `AGES`, `ROAD_AGES`,
     `RESIDENCE_LEVELS`, `WATER_LEVELS` avaient été retirées avec l'en-tête
     → remises ; le script écrit `content_oracle.json`.
   - `rules_test.gd` : `food_base_capacity` relu en flottant affecté à une
     variable `Dictionary` → `int(...)`.
   - `content_test.gd` : la variable locale `oracle` cachait la méthode
     `oracle()` → renommée `data`.
   - `ResourceStock` inconnu avant `godot --headless --path godot --import`
     → import lancé (8 classes enregistrées), plus d'erreur.
3. `pnpm run oracle:godot` → les cinq oracles écrits.
4. `npx eslint tools/godot` → 0.
5. `godot --headless --path godot --import` → code 0.
6. `godot --headless --path godot --script res://tests/run.gd` →
   **30 passés, 0 échec**, code 0.
7. Preuve que l'oracle attrape une dérive : `material_per_large_depot`
   450 → 449 dans `rules.gd` → 5 échecs, code 1 ; restauré, tests verts.
8. Mesure des copies : `same` et `oracle` ne vivent plus que dans
   `test_case.gd` ; `snake`/`normalize`/`write_oracle`/`with_modules` dans
   `tools/godot/oracle.mjs`. Plus gros fichier : 172 lignes.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - `ResourceStock` ne porte que les cinq stocks lus par `Storage` ; l'argent
    et l'or viendront avec leurs lots.
  - `Building` ne porte que `type`, `status`, `active` ; le reste (id, x, y,
    staffed, level, wood) viendra avec la simulation.
  - Les fiches Step197–Step199 décrivent l'état d'alors ; celle-ci le remplace.
- Clôture : branche `features/godot-clean`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les cinq oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **30 passés, 0 échec**, code 0.
- Mutation locale (`material_per_large_depot` 450 → 449) → code 1, puis
  restaurée et tests verts.

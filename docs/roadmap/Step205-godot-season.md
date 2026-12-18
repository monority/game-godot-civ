# Step205 — Godot : lot `domain/season` (saison, âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Direction du
propriétaire (2026-12-16) : focus âge 1, aucune règle d'âge 2 ou 3. Un lot =
une branche (`features/godot-season`, empilée sur `features/godot-road`) = un
commit.

## Temps 1 — Plan

- **Objectif** : porter `src/domain/season/season.ts` (lectures du calendrier
  dérivées du tick) : saison courante, saison maigre (hiver), ticks restants,
  ticks avant la saison maigre.
- **Règles portées** :
  - `current_season(tick)` : définition de la saison (`id`, `label`, `ticks`,
    `lean`, `heating_wood_per_bed_per_tick`), lue dans `SeasonContent.SEASONS`
    (index `floor(tick / 30) % 4`), avec repli sur le printemps si la table est
    vide ou l'index hors bornes ;
  - `is_lean_season(tick)` : vrai en hiver (`lean`) ;
  - `ticks_left_in_season(tick)` : ticks restants dans la saison, saison
    courante comprise (1..30) ;
  - `ticks_until_lean_season(tick)` : 0 pendant l'hiver, sinon ticks jusqu'à
    son début, en parcourant le calendrier (`30 × 4` ticks) ; une année
    entière si la table n'a aucune saison maigre.
- **Décisions de conception** :
  - Les fonctions reçoivent `tick: int` (elles ne lisaient que `state.tick`) ;
    aucune dépendance à un état non typé.
  - `current_season` rend le dictionnaire de `SeasonContent.SEASONS` (même
    forme que le contenu déjà porté) ; les autres fonctions le lisent ou
    lisent directement la table (`is_lean_season`).
  - Découpage modulaire : `_season_index(tick)` (index brut), `_calendar_size()`
    (30 × nombre de saisons) et `_fallback_season()` sont privés et partagés.
- **Étapes** :
  - **E1** — `godot/domain/season/season.gd` (`Season`), oracle
    `tools/godot/gen-season-oracle.mjs` → `season_oracle.json`, suite
    `godot/tests/season_test.gd`. Critère : les 14 ticks de l'oracle (bordures
    de saison, passage d'année, deuxième année) donnent la même saison, le
    même `lean`, les mêmes ticks restants et le même compte à rebours.
  - **E2** — Vérification complète, mutation, fiche + STATE, commit. Critère :
    `pnpm run oracle:godot`, `npx eslint tools/godot`, `--import`,
    `tests/run.gd` verts, mutation attrapée, arbre propre après commit.
- **Limites connues du plan** :
  - Le tick est supposé positif ou nul (le jeu ne produit que des ticks
    positifs) ; l'ancien code JS garde un reste négatif pour un tick négatif,
    ce cas n'est pas couvert.
  - La consommation de la saison (repousse, fermes au repos, feu d'hiver)
    viendra avec les modules qui l'appliquent (`gathering`, `production`,
    `heating`) ; ce lot ne porte que les lectures du calendrier.
- **Commande** : `pnpm run oracle:godot`, `npx eslint tools/godot`,
  `godot --headless --path godot --import`,
  `godot --headless --path godot --script res://tests/run.gd`.
- **Porte de sortie** : oracle `season` écrit, 57 tests verts (54 + 3), aucun
  test existant modifié, mutation de `ticks_left_in_season` ou de
  `is_lean_season` attrapée, structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (propreté 1,5/2, élégance 1,5/2, cohérence 2,
  logique 2, structure 2). Critique : le repli de saison et le calcul d'index
  auraient été recopiés dans `current_season` et `ticks_until_lean_season`.
- Correction avant exécution : `_season_index`, `_calendar_size` et
  `_fallback_season` privés, appelés par les fonctions publiques ; les
  fonctions publiques ne lisent que `tick` ou la table. Relecture : **10/10**
  (élégance 2, propreté 2, cohérence 2, logique 2, structure 2). Exécution
  autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-road` (`7c665ef`) ; branche
  `features/godot-season` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **54 passés, 0 échec**, code 0.
- Source TS relue : `src/domain/season/season.ts` (58 lignes). Contenu relu :
  `godot/content/season_content.gd` (4 saisons de 30 ticks, hiver `lean = true`,
  `heating_wood_per_bed_per_tick = 0.25`).
- Écarts repérés :
  1. `currentSeason(state)` / `isLeanSeason(tick)` prennent un état ou un
     tick : en Godot, tout prend `tick: int`.
  2. Le repli de l'ancien code (`SEASONS[0] ?? { … }`) devient
     `_fallback_season()` (table vide ou index négatif).
  3. `YEAR_TICKS` est une constante privée en TS → `_calendar_size()`.

## Temps 3 — Plan de correction

1. `Season.current_season(tick)` passe par `_season_index` et rend
   `SeasonContent.SEASONS[index]`, sinon `_fallback_season()`.
2. `is_lean_season(tick)` lit `SeasonContent.SEASONS` via `current_season` ;
   `ticks_left_in_season` et `ticks_until_lean_season` sont des formules
   séparées (pas de copie de la boucle).
3. L'oracle écrit `current_season` avec les clés snake_case
   (`heating_wood_per_bed_per_tick`) pour comparaison directe.
4. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `season.gd` est dans `domain`
  et ne cite que `domain` et `content` (`SeasonContent`) ; un `class_name`
  par fichier (`Season`), aucune entrée/sortie, aucun singleton, fonctions
  pures ; aucune règle d'âge 2 ou 3.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/season/season.gd` (`Season` : `current_season`,
  `is_lean_season`, `ticks_left_in_season`, `ticks_until_lean_season`, aides
  privées `_season_index`, `_calendar_size`, `_fallback_season`),
  `tools/godot/gen-season-oracle.mjs` → `season_oracle.json` (14 ticks :
  bordures de saison, passage d'année, deuxième année),
  `godot/tests/season_test.gd` (3 tests), inscrits dans `run.gd` et
  `oracle:godot`. Vérifié : oracle écrit, `eslint` 0, `--import` 0,
  **57 passés, 0 échec**, code 0.
- **E2** — Vérification complète : `pnpm run oracle:godot` → douze oracles
  écrits ; mutation `is_lean_season` (`lean` → `not lean`) → **échecs**, code 1
  (`test_is_lean_season_matches_oracle`, ticks 0, 1, 29, 30 affichés) ;
  restaurée → **57 passés**, code 0.
- Tailles : `season.gd` 58 lignes, `season_test.gd` 37,
  `gen-season-oracle.mjs` 26 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (fonctions courtes, aides privées uniques),
  propreté 2 (aucune copie, oracle partagé), cohérence 2 (même forme de
  dictionnaire que `SeasonContent.SEASONS`), logique 2 (`domain` → `content`
  seulement), structure 2 (un `class_name`, 58 lignes).
- Aucun critère déjà validé ne baisse : les 54 tests d'avant restent verts.

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Reporté, avec raison :
  - Les lectures sont prêtes pour les modules qui appliquent la saison
    (`gathering` repousse en hiver, `heating` feu d'hiver, `production`
    fermes au repos) ; ces règles viendront avec leurs lots d'âge 1.
  - Un tick négatif n'est pas couvert (le jeu n'en produit pas).
- Clôture : branche `features/godot-season`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les douze oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **57 passés, 0 échec**, code 0.
- Mutation locale (`is_lean_season`) → code 1, puis restaurée et tests verts.
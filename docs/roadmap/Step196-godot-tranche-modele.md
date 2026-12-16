# Step196 — Godot : tranche modèle (rng, cells) et pipeline de lot

Demande du propriétaire (2026-12-16), citée : « Codons intelligemment et
structuré. Je veux d'abord que tu fasses une pipeline. Plan - verification -
plan de correction - verification - execution - plan de correction /
amélioration et ainsi de suite ». La méthode est écrite dans
`docs/godot/PIPELINE.md` ; cette fiche est son premier passage, sur la tranche
modèle : `domain/shared/rng.gd` et `domain/shared/cells.gd`.

## Temps 1 — Plan

- Porter `src/domain/shared/rng.ts` → `godot/domain/shared/rng.gd`
  (`class_name Rng`) : mulberry32 + `hash_string`.
- Porter `src/domain/shared/cells.ts` → `godot/domain/shared/cells.gd`
  (`class_name Cells`) : `cell_key`, `parse_cell_key`, `compare_cell_coords`,
  `compare_cells_with_id`, `sorted_cell_keys`, `diamond_cells`,
  `orthogonal_neighbors`. Une case = `Vector2i`.
- Oracle : script Node `tools/godot/gen-shared-oracle.mjs` (Vite SSR, comme
  `tools/testing/ai-age1.mjs`) qui écrit `godot/tests/fixtures/rng_oracle.json`
  et `cells_oracle.json`.
- Tests : `godot/tests/rng_test.gd`, `godot/tests/cells_test.gd`, inscrits dans
  `tests/run.gd` ; gardes de structure existantes inchangées.
- Commande : `godot --headless --path godot --script res://tests/run.gd`.
- Porte : les tests Godot passent (13 attendus), dont la comparaison exacte à
  l'ancien TypeScript.

## Temps 2 — Vérification du plan

- Dépôt propre, branche `features/godot-architecture` (`851df7f`), 5 tests
  Godot verts au départ (sortie du lanceur : 5 passés, 0 échec).
- Sources lues : `rng.ts` (mulberry32, FNV-1a sur unités UTF-16),
  `cells.ts` (ordre y puis x, `localeCompare` pour l'identifiant).
- Vite SSR charge `/src/domain/shared/rng.ts` et `cells.ts` : essai OK
  (`rng42` = 0.6011037519201636, hash « NOVA » = 1192641055).
- Écart repéré : le lecteur JSON de Godot coupe les décimaux vers 15 chiffres
  → l'oracle ne doit pas stocker des flottants décimaux mais des entiers exacts.
  `compareCellsWithId` : `localeCompare` dépend de la locale ; ids d'ici en
  minuscules ASCII, `a < b` convient (limite notée).

## Temps 3 — Plan de correction

1. Oracle `rng` : stocker des **numérateurs entiers** sur 2³²
   (`Math.round(v * 4294967296)`), exacts en JSON ; le test Godot compare
   `next()` à `numerateur / 4294967296.0`.
2. `cells` : ramener `distance` à un type `int` explicite (`absi`), sinon
   erreur de analyse GDScript.
3. Oracle `cells` : ajouter `idInput` (non trié) et `idOrder` (trié), pour que
   le test trie vraiment.

## Temps 4 — Vérification du plan corrigé

Plan corrigé conforme à `Step195-architecture-godot.md` : `domain/shared`
seul dossier créé (son premier fichier), aucun import hors `content`/`domain`,
`class_name` égaux aux noms de fichiers, pas de singleton. Tests de départ
toujours verts.

## Temps 5 — Exécution

1. `rng.gd`, `cells.gd` écrits. Premier lancement : 11 passés, 2 échecs
   - `next()` : l'argument `1 | a` du mulberry32 avait été écrit `1` ;
   - `cells.gd` ne compilait pas (`distance` de type Variant) ;
   - test d'identifiant : ordre attendu écrit à la main au lieu d'être lu.
   Corrigé : `1 | _state`, `absi(int(dx))`, attente lue dans l'oracle.
2. Deuxième lancement : 12 passés, 1 échec. Les flottants différaient au-delà
   de 14 chiffres : le JSON de Godot avait tronqué les décimaux. Oracle passé
   aux numérateurs entiers (temps 3, point 1).
3. Troisième lancement : **13 passés, 0 échec**, code 0.

## Temps 6 — Plan de correction / amélioration

- Rien à corriger : la porte est prouvée.
- Reporté, avec raison :
  - `localeCompare` (TS) vs `<` (GDScript) pour l'identifiant : ids ASCII
    minuscules aujourd'hui ; à revoir si un id mixte arrive.
  - `parse_cell_key` : clé invalide → `push_error` + `Vector2i.ZERO` (l'ancien
    code lève une exception). Aucun appelant ne passe de clé invalide ; test à
    ajouter si besoin.
  - Test oracle : le script doit être relancé si `rng.ts` ou `cells.ts`
    changent (`pnpm run oracle:godot`).
- Clôture : commit unique, fiche + STATE mis à jour.

## Vérifié

- `node tools/godot/gen-shared-oracle.mjs` → `oracle ecrit`.
- `godot --headless --path godot --script res://tests/run.gd` →
  **13 passés, 0 échec**, code 0 (dont `rng_test` 3 tests, `cells_test` 5).
- `npx eslint tools/godot/gen-shared-oracle.mjs` → 0.

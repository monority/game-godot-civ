# Step206 — Godot : lot A monde, gisements et troupeau (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Direction du
propriétaire (2026-12-16) : focus âge 1, aucune règle d'âge 2 ou 3 ; décisions
du même jour : forêt libre (hors grille côté décor), nouvelle carte Godot avec
massifs bloquants, primitives GDScript, deux lots séparés (A règles, B rendu),
gibier mobile dès maintenant, humains plus tard. Un lot = une branche
(`features/godot-world`, empilée sur `features/godot-season`) = un commit.

## Temps 1 — Plan

- **Objectif** : porter le monde, les gisements finis et le troupeau mobile de
  l'âge 1 ; remplacer la carte livrée par la nouvelle carte Godot à massifs ;
  poser un état de partie typé limité à l'âge 1.
- **Décision d'état (« le plus opti »)** : `GameState` typé, minimal pour
  l'âge 1 (`tick`, `world`, `buildings`, `roads`, `wood_deposits`,
  `stone_deposits`, `food_deposits`) dans
  `godot/domain/simulation/game_state.gd`. Il grandit avec les lots au lieu
  de passer sept paramètres aux fonctions du monde.
- **Règles portées** :
  - `World` (`world.ts`) : `create(config)` (taille validée, cases bloquées
    explicites validées, `floor(w × h × 0.06)` obstacles tirés par
    `Rng(hash(seed) ^ 0x5e2d)`), `in_bounds(x, y)`, `is_blocked(x, y)`.
  - `Deposit` et `Deposits` (`deposits.ts`) : `normalize`, `capacities`,
    `regrow_adjacent`, `has_deposit_at`, `add_seeds`, `extract_adjacent`,
    `extract_from_sources` ; un `Deposit` typé (`remaining`, `capacity`,
    `kind`, `home`, `to_dict()`).
  - `Herds` (`herds.ts`) : `move_game_herds(state)` (tous les 10 ticks, chance
    0,5, pas orthogonal vers une case libre dans le rayon 2 de l'aire, tirage
    `hash(seed|herd|home|tick) ^ 0x68e2d`, tri canonique des clés) et
    `herd_range_cells(state, key)` (losange de rayon 2 autour de l'aire, vide
    si le terrain n'est pas un gibier vivant).
- **Nouvelle carte Godot** (`godot/content/world_content.gd`,
  `WORLD_CONFIG`) : 24 × 24, graine `nova-default`, 32 obstacles tirés +
  35 cases de massif (`blocked_cells`, trois massifs : nord-est, ouest,
  sud-est), 8 bois (400), 6 pierres (300) au pied des massifs, 16 cueillettes
  (2000) et 6 gibiers (800, `kind = "game"`). Vérifié avant plan : aucun
  gisement sur une case bloquée (obstacles tirés compris), chaque gisement a
  au moins une voisine libre, aucune collision entre gisements.
- **Conséquence sur l'oracle `content`** : la carte n'est plus la carte TS
  (décision du propriétaire) ; `gen-content-oracle.mjs` n'écrit plus `world`
  et `content_test.gd` remplace cette comparaison par un test d'invariants de
  la nouvelle carte (taille, graine, massifs, comptes, gisements hors cases
  bloquées, voisine libre par gisement). Le reste du catalogue reste comparé à
  l'identique ; aucune autre assertion ne bouge.
- **Étapes** :
  - **E1** — `World`, `GameState`, oracle `gen-world-oracle.mjs` +
    `world_test.gd`. Critère : monde et sondes `in_bounds`/`is_blocked`
    identiques à l'oracle.
  - **E2** — `Deposit`, `Deposits`, oracle `gen-deposits-oracle.mjs` +
    `deposits_test.gd` + aide partagée `deposits_from` dans
    `test_case.gd`. Critère : normalisation, capacités, ajout, extraction,
    repousse et présence identiques à l'oracle.
  - **E3** — `Herds`, oracle `gen-herds-oracle.mjs` + `herds_test.gd`.
    Critère : pas, positions après déplacement et zones de troupeau
    identiques à l'oracle (ticks hors battement, cases bloquées, routes,
    bâtiments, autres gisements, aire, troupeau vide).
  - **E4** — Nouvelle carte `WORLD_CONFIG` + invariants dans
    `content_test.gd` + retrait de `world` de l'oracle `content`. Critère :
    carte valide, tests de contenu restants verts.
  - **E5** — Vérification complète, mutation, fiche + STATE, commit. Critère :
    `pnpm run oracle:godot`, `npx eslint tools/godot`, `--import`,
    `tests/run.gd` verts, mutation attrapée, arbre propre après commit.
- **Limites connues du plan** :
  - `normalizeDeposits` lève sur un montant invalide (négatif ou non fini) ;
    en Godot : `push_error` + dictionnaire vide (cas non couvert par l'oracle).
  - `createWorld` lève sur une taille ou une case bloquée hors bornes ;
    en Godot : `push_error` + `null`.
  - `herd_range_cells` rend `null` en TS ; en Godot il rend un tableau vide
    (un troupeau vivant a toujours des cases).
  - Le décor (forêt libre, montagne, jeton gibier) vient au lot B ; aucune
    règle d'âge 2 ou 3.
- **Porte de sortie** : oracles `world`, `deposits`, `herds` écrits, oracle
  `content` sans `world` mais invariant nouvelle carte testé, 65 tests verts
  (57 + 2 + 3 + 2 + 1 invariant), mutation de `World.create` ou `Herds`
  attrapée, structure verte.

### Note du plan (boucle du vault)

- Première note : **9/10** (propreté 1,5/2, structure 2, logique 2,
  élégance 1,5, cohérence 2). Critique : la carte à massifs était décrite dans
  le plan sans invariants automatiques, et `Deposit` aurait pu rester un
  dictionnaire non typé.
- Correction avant exécution : `Deposit` typé avec `to_dict()`, test
  d'invariants de la nouvelle carte dans `content_test.gd`, helpers
  `deposits_from` partagés. Relecture : **10/10** (élégance 2, propreté 2,
  cohérence 2, logique 2, structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Dépôt propre sur `features/godot-season` (`6d9f5f1`) ; branche
  `features/godot-world` créée depuis celle-ci.
- Tests de départ verts : `godot --headless --path godot --script
  res://tests/run.gd` → **57 passés, 0 échec**, code 0.
- Sources TS relues : `world.ts` (97 lignes), `deposits.ts` (166),
  `herds.ts` (106), `placement.ts` (règles de sol), `foraging.ts` (reporté à
  l'ouverture). Contenu relu : `godot/content/world_content.gd`.
- Écarts repérés :
  1. `moveGameHerds(state)` lit `tick`, `foodDeposits`, `woodDeposits`,
     `stoneDeposits`, `roads`, `buildings`, `world`, `worldConfig.seed` →
     `GameState` minimal + `World.seed`.
  2. `herdRangeCells` rend `null` → tableau vide en Godot.
  3. `normalizeDeposits` lève sur un montant invalide → `push_error` + `{}`.
  4. La carte change (décision propriétaire) → oracle `content` sans `world`,
     invariants Godot à la place.
- Contrôle préalable de la carte (script ponctuel sur l'ancien code) :
  35 cases de massif, 36 gisements, 0 gisement sur case bloquée, 0 collision,
  chaque gisement avec une voisine libre → **OK**.

## Temps 3 — Plan de correction

1. `GameState` créé en E1 et passé à `Herds` ; `World` porte `seed`.
2. `Deposits.From` : `Deposit.kind = ""` pour « absent » (cueillette) et
   `Deposit.home = ""` pour « la case courante » ; `to_dict()` omet les champs
   vides pour comparer à l'oracle.
3. `gen-herds-oracle.mjs` écrit les gisements d'entrée et de sortie sous la
   forme `to_dict()` ; le test compare via `deposits_from`.
4. `content_test.gd` : nouveau test d'invariants de la carte, ancien test
   renommé `test_openings_and_water_match_oracle` (même contenu moins la
   carte).
5. Aucun autre écart.

## Temps 4 — Vérification du plan corrigé

- Conforme à `Step195-architecture-godot.md` : `world/`, `simulation/` dans
  `domain` ; `domain` cite `domain`, `content` et `shared` uniquement ; un
  `class_name` par fichier (`World`, `Deposit`, `Deposits`, `Herds`,
  `GameState`) ; aucune entrée/sortie, aucun singleton, fonctions pures ou
  mutations explicites.
- Les tests de départ sont verts (même sortie qu'au temps 2).

## Temps 5 — Exécution

- **E1** — `godot/domain/world/world.gd` (`World.create`, `in_bounds`,
  `is_blocked`), `godot/domain/simulation/game_state.gd` (`GameState`),
  `tools/godot/gen-world-oracle.mjs` → `world_oracle.json` (3 créations dont
  cases bloquées dupliquées, 1 sonde × 7 points), `godot/tests/world_test.gd`
  (2 tests). Vérifié : oracle écrit, `--import` 0, **59 passés**.
- **E2** — `godot/domain/world/deposit.gd` (`Deposit`, `to_dict`),
  `godot/domain/world/deposits.gd` (`Deposits` : `normalize`, `capacities`,
  `add_seeds`, `has_deposit_at`, `extract_adjacent`, `extract_from_sources`,
  `regrow_adjacent`), `gen-deposits-oracle.mjs` → `deposits_oracle.json`,
  `deposits_test.gd` (4 tests), aides `deposits_from` / `deposits_to_dict`
  dans `test_case.gd`, `serialize_deposits` et `clone_data` dans `oracle.mjs`.
  Vérifié : **63 passés**.
- **E3** — `godot/domain/world/herds.gd` (`Herds.move_game_herds`,
  `herd_range_cells`), `gen-herds-oracle.mjs` → `herds_oracle.json`
  (37 cas de déplacement, 5 cas de zone), `herds_test.gd` (2 tests).
  Vérifié : `eslint` 0, `--import` 0 (un lancement sans import avait laissé
  `Herds` non déclaré → relancé), **65 passés**.
- **E4** — `godot/content/world_content.gd` : `WORLD_CONFIG` remplace
  `SHIPPED_WORLD_CONFIG` (24 × 24, 35 cases de massif, 8 bois, 6 pierres au
  pied des massifs, 16 cueillettes, 6 gibiers) ; `gen-content-oracle.mjs`
  n'écrit plus `world` ; `content_test.gd` gagne
  `test_world_map_is_sound` (tailles, comptes, genres, aires du gibier, cases
  distinctes, gisements hors cases bloquées, voisine libre, pierre au pied
  d'un massif) et renomme son ancien test en
  `test_openings_and_water_match_oracle`. Vérifié : `pnpm run oracle:godot` →
  quatorze oracles écrits, `eslint` 0, `--import` 0,
  **66 passés, 0 échec**, code 0.
- **E5** — Mutations de contrôle :
  - `World.create` (0.06 → 0.07) → **2 échecs**, code 1 ; restauré ;
  - `Herds._herd_targets` (`>` → `>=`) → d'abord **non attrapée** (aucun
    cas n'avait de cible à distance 2) ; cas d'oracle `radius_boundary`
    ajouté (troupeau en `6,5`, aire `5,5`) → mutation **attrapée**
    (65 passés, 1 échec, code 1) ; restaurée → **66 passés**, code 0.
- Tailles : `deposits.gd` 142 lignes, `herds.gd` 83, `content_test.gd` 238,
  `herds_test.gd` 54 ; fonctions sous 60 lignes.

### Note du résultat (boucle du vault)

- **10/10 après correction** : élégance 2 (types `World`, `Deposit`,
  `Deposits`, `Herds`, `GameState`), propreté 2 (aides partagées, aucune
  copie), cohérence 2 (mêmes conventions que les lots précédents), logique 2
  (`domain` → `domain`/`content`/`shared`), structure 2 (un `class_name` par
  fichier, fichiers sous 300 lignes).
- Le premier passage laissait une règle du rayon non prouvée (mutation non
  attrapée) : cas d'oracle corrigé, mutation rejouée, aucun critère déjà
  validé dégradé (66 tests verts).

## Temps 6 — Plan de correction / amélioration

- Aucun échec restant : la porte est prouvée.
- Écart de plan consigné : la porte annonçait 65 tests ; mesuré **66**
  (57 + 2 monde + 4 gisements + 2 troupeaux + 1 invariant de carte). Aucune
  assertion retirée.
- Corrigé en route : `structuredClone` refusé par ESLint (`no-undef`) →
  `clone_data` partagé dans `oracle.mjs` ; cas de rayon du troupeau sans cible
  à distance 2 → cas `radius_boundary` ajouté.
- Reporté, avec raison :
  - Lot B (rendu primitif) : carte, forêt libre (arbres hors grille, décalage
    et taille par graine), montagne autour des massifs, jeton de troupeau.
  - `foraging.ts` (plan des terrains de cueillette) et l'ouverture village
    (Centre + dépôt de départ) → lot ouverture.
  - Décisions de pose (coût, âge, sol) → lot commandes ; humains et chantier
    après la boucle de jeu.
- Clôture : branche `features/godot-world`, un commit, fiche + STATE mis à
  jour.

## Vérifié

- `pnpm run oracle:godot` → les quatorze oracles écrits.
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **66 passés, 0 échec**, code 0.
- Mutations locales (`World.create` 0.06 → 0.07 ; `Herds` `>` → `>=` après
  ajout du cas `radius_boundary`) → code 1, puis restaurées et tests verts.
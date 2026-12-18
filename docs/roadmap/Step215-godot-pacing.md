# Step215 — Godot : ralentir le rythme du jeu (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, demande du propriétaire (2026-12-16), citée : « Il y a un gros
problème de rythme, ça va beaucoup trop rapidement. La satisfaction et tout,
l'eau, tout ça, ça va trop vite. C'est censé être un jeu lent, c'est un city
builder, simulation, un peu comme Kingdom Reborn, The Crust, faut que les choses
soient lentes, c'est pas la crise elle va pas arriver d'un coup comme ça. »
Branche `features/godot-pacing` (empilée sur `features/godot-selection-highlight`,
`407cacf`), un commit, non poussé.

## Temps 1 — Plan

- **Problème mesuré** : dans Godot, `RunClock.TICKS_PER_SECOND` vaut 2,0 (deux
  ticks par seconde à 1×), alors que la référence TS est à 1 tick/s. En plus,
  la satisfaction perd 2 points par tick et la pression hydrique en gagne 4 au
  blackout. À 1×, la jauge de satisfaction perd donc 4 points par seconde et la
  pression monte de 8 points par seconde : la crise hydrique arrive de 0 à 100
  en 12,5 s. Ce n'est pas le rythme d'un city builder lent.
- **But** : ralentir le temps réel et les pentes des deux jauges, sans changer
  les lois ni ouvrir l'âge 2 ou 3. Le tick reste l'unité de simulation ; seule
  son horloge et deux valeurs de difficulté changent.
- **Référence TS (source des oracles)** :
  - `SATISFACTION_DECAY_PER_TICK` 2 → 1 (`src/domain/population/satisfaction.ts`) ;
  - `WATER_PRESSURE_GAIN_AT_BLACKOUT` 4 → 1 (`src/domain/water/water.ts`) ;
  - `BASE_TICK_MS` 1 000 → 2 000, soit 0,5 tick/s à 1× (`src/app/loop.ts`) ;
  - `SPEED_SETTINGS` : 1× = 0,5, 2× = 1, 4× = 2, 8× = 4 ticks/s
    (`src/app/ui/kit.ts`) ; défaut de session 0,5 (`src/app/session.ts`) ;
  - tests TS qui épinglent les anciennes valeurs mis à jour sans relâcher
    d'assertion : `satisfaction.test.ts`, `water.test.ts`,
    `water-crisis.test.ts`, `rules.test.ts`, `pace.test.ts`, `loop.test.ts` ;
  - `docs/game/12-SESSION-CONTRACT.md` : paragraphe de rythme mis à jour.
- **Godot** :
  - `Rules.SatisfactionRules.decay_per_tick` 2 → 1 ;
  - `Rules.WaterRules.pressure_gain_at_blackout` 4 → 1 ;
  - `RunClock.TICKS_PER_SECOND` 2,0 → 0,5 ;
  - commentaires de `Satisfaction` et `RunClock` alignés.
- **Oracles** : `pnpm run oracle:godot` régénère `rules_oracle.json`,
  `water_oracle.json` et `tick_oracle.json` ; les autres oracles restent
  inchangés (aucune autre loi touchée).
- **Tests Godot** :
  - `godot/tests/pace_test.gd` (2 tests) : horloge et saison en secondes
    (1 tick toutes les 2 s, saison 60 s, année 240 s) ; pentes des jauges et
    délais réels (satisfaction 100 → 50 en 100 s, premier départ après 180 s
    sous 50, pression 0 → 100 en 200 s) ;
  - `tick_test.gd` : test de `RunClock` mis à jour pour 0,5 tick/s ;
  - `run.gd` inscrit `pace_test.gd`.
- **Rythme obtenu à 1×** : 1 tick toutes les 2 s ; saison 30 ticks = 60 s ;
  année 4 min ; satisfaction 1 point/tick = 0,5 point/s (100 → 50 en 100 s,
  départ après 90 ticks sous 50 = 180 s, soit 4 min 40 du plein au premier
  départ) ; pression 1 point/tick = 0,5 point/s (0 → 100 en 200 s, bande grave
  à 75 en 150 s) ; récupération 0,5 point/s. À 4× : 2 ticks/s, saison 15 s,
  année 1 min, satisfaction 100 → 50 en 25 s, crise en 50 s (accéléré choisi
  par le joueur).
- **Porte de sortie** : tests TS touchés verts, selfplay et scénarios verts,
  oracles régénérés, tests Godot verts (107), capture 1280×800 regardée,
  mutations attrapées, structure verte, aucune règle d'âge 2 ou 3, commit non
  poussé.
- **Limites connues** : la durée d'une saison reste 30 ticks ; la pente de
  récupération reste 1 point/tick (les deux pentes sont désormais égales) ; pas
  de nouvelle difficulté ; l'application TS reste la référence de parité même
  si le jeu livré est Godot.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) ne pas changer seulement l'horloge, sinon les
  jauges sautent encore de 2 et 4 points par tick ; (2) garder la parité TS en
  changeant la référence et les oracles, pas seulement Godot ; (3) ne pas
  relâcher les tests TS qui épinglent les anciennes pentes ; (4) vérifier que
  le selfplay et les scénarios ne cassent pas.
- Corrections avant exécution : changement des deux pentes dans la référence
  TS et dans Godot, horloge 0,5 tick/s des deux côtés, test de rythme Godot
  chiffré en secondes, test de proportionnalité de l'eau conservé avec un jeu
  de règles à gain 4. Relecture : **10/10**. Exécution autorisée.

## Temps 2 — Vérification du plan

- Branche `features/godot-pacing` depuis `features/godot-selection-highlight`
  (`407cacf`), dépôt propre.
- Tests de départ : `godot --headless --path godot --script res://tests/run.gd`
  → **105 passés, 0 échec**, code 0.
- Oracles de départ : `pnpm run oracle:godot` → 21 oracles écrits, dépôt propre
  (aucune dérive). `npx eslint tools/godot` → 0.
- Sources relues : `src/domain/population/satisfaction.ts`,
  `src/domain/water/water.ts`, `src/app/loop.ts`, `src/app/ui/kit.ts`,
  `src/app/session.ts`, `tests/pace.test.ts`, `tests/loop.test.ts`,
  `tests/satisfaction.test.ts`, `tests/water.test.ts`,
  `tests/water-crisis.test.ts`, `tests/rules.test.ts` ; côté Godot :
  `godot/domain/rules/rules.gd`, `godot/domain/population/satisfaction.gd`,
  `godot/domain/water/water.gd`, `godot/application/run_clock.gd`,
  `godot/tests/tick_test.gd`, `godot/tests/water_test.gd`,
  `godot/tests/info_panel_test.gd`, `godot/tests/structure_test.gd`.
- Écart trouvé : `RunClock.TICKS_PER_SECOND = 2.0` dans Godot contre
  `BASE_TICK_MS = 1000` (1 tick/s) dans la référence TS. Le portage Godot
  tournait deux fois plus vite que la référence.
- Mesure d'essai (pentes seules, avant modification de l'horloge) : 10 tests
  unitaires TS échouent (4 satisfaction, 3 water, 2 water-crisis, 1 rules) ;
  `tests/selfplay.test.ts` → 16/16 verts ; `pnpm run test:scenarios` → 9/9
  verts. Le changement est donc contenu aux tests qui épinglent les pentes.

## Temps 3 — Plan de correction

- **Tests TS** (aucune assertion relâchée, valeurs recalculées) :
  - `satisfaction.test.ts` : bande (70 → 67 en 3 ticks), colonie vide (100 →
    99), Centre posé (100 → 99), glissement (99 puis 97 en deux ticks) ;
  - `water.test.ts` : gain standard 1 au blackout ; proportionnalité testée
    avec `pressureGainAtBlackout: 4` ; pression du tick sec 1 ; plafond atteint
    en 100 ticks de blackout ;
  - `water-crisis.test.ts` : après 40 ticks de soif, satisfaction 60 (au-dessus
    du seuil) puis 200 ticks pour le départ par la bande ; premier tick
    critique après 99 ticks à 99 puis 1 tick ;
  - `rules.test.ts` : pente standard 1 point (99) ;
  - `pace.test.ts` et `loop.test.ts` : 2 000 ms à 1×, 0,5 tick/s, 8× = 4 ticks/s,
    année 240 s, saison 60 s.
- **Godot** : `rules.gd`, `run_clock.gd`, commentaires, `tick_test.gd`,
  `pace_test.gd`, `run.gd`.
- **Oracles** : régénérer après les changements TS, relire le diff des trois
  oracles touchés.

## Temps 4 — Vérification du plan corrigé

- `pace_test.gd` vit dans `tests/` (aucune couche de production neuve) ;
  `Rules` reste dans `domain`, `RunClock` dans `application`.
- Tailles prévues : `pace_test.gd` ≤ 60 lignes, `tick_test.gd` ≤ 170,
  `run.gd` ≤ 35 ; fonctions ≤ 60 lignes.
- Aucune règle d'âge 2 ou 3 n'est ajoutée : seules deux valeurs de la
  difficulté `standard` et l'horloge changent.
- Les oracles `rules`, `water` et `tick` changent ; les 18 autres restent
  identiques (vérifié par `git diff --stat`).

## Temps 5 — Exécution

- **E1 — Référence TS** : `SATISFACTION_DECAY_PER_TICK` 2 → 1,
  `WATER_PRESSURE_GAIN_AT_BLACKOUT` 4 → 1, `BASE_TICK_MS` 1 000 → 2 000,
  `SPEED_SETTINGS` 0,5 / 1 / 2 / 4, défaut de session 0,5, commentaires et
  paragraphe de rythme de `docs/game/12-SESSION-CONTRACT.md`.
- **E2 — Tests TS** : `satisfaction.test.ts` (4 tests), `water.test.ts` (3),
  `water-crisis.test.ts` (2), `rules.test.ts` (1), `pace.test.ts`,
  `loop.test.ts` mis aux nouvelles valeurs. Le test de proportionnalité de
  l'eau garde ses cas avec un jeu de règles à gain 4 (`HIGH_GAIN`).
  Incident trouvé par la suite complète : 7 tests de plus (population,
  session-contract, famine-recovery) supposaient qu'une colonie passive perd
  un colon dès 120 ticks ou que la jauge passe sous 50 en moins de 40 ticks.
  Corrigé sans relâcher d'assertion : premier départ daté au tick 140, fenêtre
  de 120 ticks sans perte, scénarios E1/E2/E3 à population épinglée (la jauge
  reste au-dessus du seuil d'admission plus longtemps) et planchers re-mesurés
  (E1 93, E2 85, E3 58).
- **E3 — Oracles** : `pnpm run oracle:godot` → 21 oracles écrits ; seuls
  `rules_oracle.json`, `water_oracle.json` et `tick_oracle.json` changent
  (18 identiques, vérifié par `git diff --stat`).
- **E4 — Godot** : `Rules` (pente 1, gain 1), `RunClock` (0,5 tick/s),
  commentaire de `Satisfaction`, test `RunClock` de `tick_test.gd`,
  `pace_test.gd` (48 lignes, 2 tests), `run.gd` (66 lignes).
- **E5 — Vérifications** :
  - `pnpm run typecheck` → 0 ; `npx eslint .` → 0 ;
  - `pnpm test` → **63 fichiers verts, 7 sautés ; 510 passés, 10 sautés,
    0 échec**, code 0 (selfplay compris : 16/16) ;
  - `pnpm run test:scenarios` → **9/9**, code 0 ;
  - `godot --headless --path godot --import` → 0 ;
  - `godot --headless --path godot --script res://tests/run.gd` →
    **107 passés, 0 échec**, code 0 ;
  - `npx eslint tools/godot` → 0 ;
  - **Mutations** (chacune attrapée, puis restaurée) :
    - M1 `RunClock.TICKS_PER_SECOND` 0,5 → 2,0 → **104 passés, 3 échecs** ;
    - M2 `Rules.SatisfactionRules.decay_per_tick` 1 → 2 → **104 passés,
      3 échecs** ;
    - M3 `Rules.WaterRules.pressure_gain_at_blackout` 1 → 4 → **104 passés,
      3 échecs** ;
    - M4 `RunClock.advance` sans `TICKS_PER_SECOND` → **105 passés,
      2 échecs** ;
    - restaurées : **107 passés, 0 échec**, code 0.
  - **Capture 1280×800 regardée** (`~/.agent-box/game-build.sh shots`,
    3,7 s de jeu) : « Tick 1 · Printemps », « Satisfaction : 99/100
    (prospère) », « Eau : pression 1/100 (normale) », « Saison : Printemps
    (29 ticks restants) » ; l'ancienne horloge aurait montré le tick 7 et
    déjà 86/100 et 28/100.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : le rythme à 1× est de 0,5 tick/s (saison 60 s, année
  4 min), la satisfaction perd 0,5 point/s et la pression gagne 0,5 point/s
  (crise en 200 s depuis zéro) ; 107 tests Godot verts, 510 tests TS verts,
  9/9 scénarios, 4 mutations attrapées, capture lue, oracles régénérés.
- Reporté, avec raison :
  - Durée de saison toujours 30 ticks (60 s à 1×) : le propriétaire n'a pas
    demandé de changer le calendrier ; un lot séparé pourra l'allonger si le
    besoin se confirme.
  - Pente de récupération toujours 1 point/tick : les deux pentes de la
    satisfaction sont désormais égales ; un ralentissement asymétrique
    demanderait une nouvelle règle (nombre de ticks par point).
  - Choix de difficulté : une seule difficulté `standard` ; le rythme est un
    réglage global, pas encore une option de menu.
  - Accélération 4× : encore rapide (2 ticks/s) ; c'est un choix explicite du
    joueur, la vitesse 1× restant le rythme de référence.
- Clôture : branche `features/godot-pacing`, un commit, fiche + STATE.

## Vérifié

- `pnpm run oracle:godot` → 21 oracles écrits ; 3 modifiés (`rules`, `water`,
  `tick`), 18 inchangés.
- `pnpm run typecheck` → 0 ; `npx eslint .` → 0 ;
  `npx eslint tools/godot` → 0.
- `pnpm test` → **510 passés, 10 sautés, 0 échec** (63 fichiers verts,
  7 sautés), code 0 ; selfplay 16/16.
- `pnpm run test:scenarios` → **9/9**, code 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **107 passés, 0 échec**, code 0.
- Mutations locales (4) → 2 ou 3 échecs chacune, puis restaurées et
  **107 passés**.
- Capture 1280×800 de la scène réelle regardée : tick 1 après 3,7 s,
  satisfaction 99/100, pression 1/100, saison 29 ticks restants.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (deux valeurs de difficulté et une horloge, aucune
  loi nouvelle), propreté 2 (référence TS et Godot alignées, commentaires à
  jour, aucun doublon de règle), cohérence 2 (les jauges et l'horloge disent
  la même chose en secondes, le contrat de session est mis à jour),
  logique 2 (crise hydrique en 200 s au lieu de 12,5 s, satisfaction en 100 s
  au lieu de 25 s pour passer sous 50), structure 2 (107 tests Godot verts,
  510 tests TS verts, 4 mutations attrapées, oracles régénérés).
- Boucle bornée : 7 tests TS supplémentaires corrigés après la suite complète
  (admission pendant le déficit, dates de départ passives) ; aucune assertion
  relâchée, les valeurs sont datées et re-mesurées.

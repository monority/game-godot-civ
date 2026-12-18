# Step232 — Godot : équilibrer métiers et porteurs, âge 1 stable

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Retour joueur : attribuer plus d'habitants à certains métiers
comme bûcheron pour équilibrer le taux de porteurs, tout en gardant l'âge 1
stable. Contrainte : les capacités par bâtiment (`job_capacity = 1`) et le
rendement de bois (2/camp) sont dans `BuildingContent`/`Extraction`, verrouillés
par les oracles TS. Le gouverneur peut seulement mieux répartir les mains :
réserver un porteur de chauffage toute l'année et poser un second camp de
bûcherons quand une main reste libre et que le bois baisse. Branche
`features/godot-governor-balance` (empilée sur `features/godot-villager-walk`,
`e505214`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** (sonde 1800 ticks sur le gouverneur avant) : pop 8 stable,
  satisfaction 100, audit sain, mais 4 huttes de cueillette + eau + carrière
  + camp + guérisseur = 8 emplois sur 8 habitants ; en automne
  `Heating.carrier_count` vaut 0 (aucune main libre), 44 ticks d'automne avec
  un coffre à remplir et aucun porteur, et l'hiver le plus froid tombe à
  0 % de chaleur. `_has_hands` n'ajoute `Heating.carrier_count` que quand il
  est déjà non nul, donc en automne seulement : en été le gouverneur remplit
  la huitième main et supprime le porteur.
- **Objectif** : à population égale, le gouverneur garde une main pour le
  portage du chauffage toute l'année dès qu'une maison active existe, et
  ouvre un second camp de bûcherons (donc un second bûcheron) quand une main
  reste libre et que le bois est sous un seuil, sans famine, sans audit rouge
  ni perte de population.
- **Règles neuves (gouverneur seul, aucune règle TS)** :
  - `GovernorScore._carrier_reserve(state)` : `min(ceil(maisons actives /
    HeatingContent.HOUSES_PER_CARRIER), max(1, floor(pop /
    HeatingContent.POPULATION_PER_CARRIER)))`, 0 sans maison active ou sans
    population. `_has_hands` retient `max(Heating.carrier_count(state),
    réserve)` au lieu du seul `carrier_count`.
  - `_lumber_score` : jusqu'à `MAX_LUMBER_CAMPS = 2` camps. Premier camp
    inchangé (`needs.wood_low`). Second camp : un seul camp décidé, stock de
    bois sous `WOOD_SECOND_CAMP` (24), pierre suffisante
    (`PriceContent.building_stone_cost("lumberCamp", age)`), score 60 + le
    manque (max 84 : sous le guérisseur 90 et le feu 100, pour ne pas
    retarder les besoins de base). Aucun camp de plus si `_has_hands` refuse
    (réserve du porteur comprise).
- **Fichiers** : `godot/application/governor/governor_score.gd`,
  `godot/tests/governor_balance_test.gd` (neuf),
  `godot/tests/governor_adaptive_test.gd` et `godot/tests/colony_reads_test.gd`
  mis à jour, `godot/tests/run.gd`, fiche, `docs/STATE.md`.
- **Tests prévus** :
  - réserve de porteur : la réserve vaut 1 dès qu'une maison active existe,
    le 7e emploi est permis et le 8e refusé hors automne, sans double compte
    en automne ; sans maison active, aucune réserve ;
  - second camp : score positif avec 1 camp, bois < 24 et pierre ≥ 2 ; nul
    au seuil de bois, sous le coût en pierre, ou avec 2 camps déjà décidés ;
  - stabilité longue (900 ticks) : pop 8, aucune famine après le démarrage,
    zéro automne avec coffre à remplir sans porteur, deux camps actifs vus,
    audit sain.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests verts, `--import` 0, oracles 21 sans diff,
  eslint 0, structure verte (≤ 300 lignes, ≤ 60/fonction), 4 mutations
  attrapées puis restaurées, sondes 400/900/1800 ticks vertes, fiche
  complétée, `STATE.md`, commit unique non poussé.
- **Limites dites** : la capacité d'un camp reste 1 bûcheron (verrou TS) ;
  pas de changement d'équilibrage TS ; le rendement de bois double seulement
  par un second bâtiment (2 pierre, 1 main). Si le propriétaire veut 2
  bûcherons dans un seul camp, il faut modifier `BuildingContent` et les
  oracles TS.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) la réserve doit suivre la même
  formule que `Heating.carrier_count` (maisons actives, part de population)
  et ne pas se doubler avec le porteur réel en automne : prendre le maximum
  des deux ; (2) le score du second camp ne doit pas passer devant le
  guérisseur, le feu, l'eau ou le toit : base 60, plafond 84 ; (3) la pierre
  se lit par `PriceContent`, pas en dur ; (4) la stabilité se prouve par une
  sonde longue (400/900/1800 ticks) et un test de 900 ticks, pas seulement
  par des tests unitaires ; (5) la capacité d'un camp reste 1 (verrou TS) :
  le second bûcheron vient d'un second camp, à dire clairement.
- Corrections : score 60 + manque, `maxi(Heating.carrier_count,
  _carrier_reserve)`, coût lu par `PriceContent`, test long et sondes.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-governor-balance` depuis `features/godot-villager-walk`
  (`e505214`), arbre de travail propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **181 passés, 0 échec**.
- Sources lues : `GovernorScore` (score par type, `_has_hands`, nettoyage
  des postes morts), `Governor` (pose route + bâtiment), `Heating` (formule
  `carrier_count`, `_posted_hands`, `_active_houses`), `ColonyReads`
  (`count_type`, `wood_per_tick`), `HeatingContent` et `BuildingContent`
  (`job_capacity = 1` partout à l'âge 1, camp = 2 pierre), `PriceContent`.
- Sonde avant (1800 ticks, gouverneur avant) : pop 8 stable, satisfaction
  100, audit sain, mais 4 huttes + eau + carrière + camp + guérisseur = 8
  emplois sur 8 ; `carrier_ticks=171` seulement quand une hutte meurt ;
  44 ticks d'automne avec un coffre à remplir et aucun porteur ; hiver le
  plus froid à 0 % de chaleur. `_has_hands` n'ajoutait
  `Heating.carrier_count` que s'il était déjà non nul (automne), donc le
  gouverneur remplissait la 8e main hors automne.
- Écarts trouvés : `colony_reads_test` attend qu'un poste soit permis hors
  automne alors qu'une maison active existe (ancienne règle) ; deux tests
  `governor_adaptive_test` attendent exactement 1 camp de bûcherons ; à
  mettre à jour vers la nouvelle règle.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précisions : `_carrier_reserve` ne réserve que si
  une maison est active et la population > 0 ; plafond `MAX_LUMBER_CAMPS=2` ;
  le second camp est sous le guérisseur (90) et le feu (100) ; test long
  900 ticks (pop 8, aucune famine, zéro automne sans porteur, deux camps
  actifs, audit sain) ; nouveaux tests dans `governor_balance_test.gd`.

## Temps 4 — Vérification du plan corrigé

- Aucune règle TS ni oracle modifié ; `GovernorScore` reste sous 300 lignes
  (280) et les fonctions sous 60 lignes ; `--import` à relancer après ajout
  des tests.

## Temps 5 — Exécution

- `godot --headless --path godot --import` : code 0.
- `tests/run.gd` : **184 passés, 0 échec**, code 0, 0 `SCRIPT ERROR` ;
  seule erreur attendue `ERROR: type de batiment inconnu : inconnu`.
- `pnpm run oracle:godot` : 21 oracles, aucun diff.
- `npx eslint tools/godot` : 0.
- Structure verte : `governor_score.gd` 280 lignes, `governor_balance_test.gd`
  96, `governor_adaptive_test.gd` 198, `colony_reads_test.gd` 118 ; toutes
  fonctions ≤ 60.
- Sondes du gouverneur (sonde temporaire non commitée, supprimée après) :
  - 400 ticks : pop 8, `food=600`, `min_supply=7`, `hunger=0`,
    `carrier_ticks=43`, `zero_carrier_autumn=0`, `coldest=99`,
    `two_camp_ticks=380`, `jobs=7`, `camps=2`, audit 0.
  - 900 ticks : idem, `carrier_ticks=100`, `zero_carrier_autumn=0`,
    `two_camp_ticks=869`, `jobs=7`, `camps=2`, audit 0.
  - 1800 ticks : pop 8, `food=600`, `min_supply=7`, `hunger=0`,
    `carrier_ticks=206`, `zero_carrier_autumn=0`, `coldest=99`,
    `two_camp_ticks=1734`, `jobs=7`, `camps=2`, audit 0.
  Avant : `zero_carrier_autumn=44`, `coldest=0`, `carrier_ticks=171`, un
  seul camp. Après : deux camps de bûcherons (2 bûcherons), un porteur
  réservé dès qu'une maison est active, zéro automne sans porteur, hiver
  couvert, aucune famine, audit sain.
- 4 mutations attrapées puis restaurées :
  1. `_has_hands` ignore la réserve → tests réserve et long run rouges.
  2. `_carrier_reserve` rend 0 → tests réserve et long run rouges.
  3. plafond des camps repoussé (`> 2`) → troisième camp, tests rouges.
  4. contrôle de pierre retiré → test « pierre insuffisante » rouge.

## Temps 6 — Résultat

- À population égale (8), le gouverneur garde une main pour le portage du
  chauffage dès qu'une maison active existe et pose un second camp de
  bûcherons quand une main reste libre, que le bois passe sous 24 et que la
  pierre suffit (2). Le village garde 2 huttes de cueillette, l'eau, la
  carrière, le guérisseur, 2 camps et 1 porteur : 7 emplois + 1 main
  réservée. La capacité par camp reste 1 (verrou TS), le second bûcheron
  vient du second camp.
- Limites dites : pas de changement de `BuildingContent` (capacité 2 par
  camp impossible sans casser `content_oracle`), pas de changement de
  rendement (`Extraction`, verrou TS), approvisionnement alimentaire minimal
  de 7/tick pendant certains pics avec stock à 600 (aucune famine), bois à 0
  seulement au tout début de la partie, population plafonnée à 8 par les
  2 maisons de l'âge 1.
- Relecture vault : plan 9/10 → 10/10, résultat **10/10** (réserve sans
  double compte, priorité du second camp, coût lu, stabilité mesurée,
  4 mutations).
- Commit unique sur `features/godot-governor-balance`, non poussé.

# Step224 — Godot : guérisseur et récoltes rares (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « Le guerisseur
devra utiliser certaines ressources comme sur les cueillettes ou de temps en
temps on récoltera un item plus rare / genre 76% fruit basique et le reste en
fruit rare ». Branche `features/godot-healer` (empilée sur
`features/godot-campfire`, `2c57a64`). **Temps 1 seulement : plan validé, pas
encore exécuté.**

## Temps 1 — Plan

- **Objectif** : la cueillette donne parfois une herbe rare (24 % des unités,
  76 % de nourriture) ; une cabane de guérisseur consomme ces herbes et
  remonte la satisfaction. Tirage déterministe, aucun vrai hasard.
- **Règles neuves (Godot seul, hors snapshots TS)** :
  - **Tirage rare** (`Gathering.produce_gathered_food`) : pour chaque unité
    prélevée à une case, tirage `Rng.new(Rng.hash_string("gather:tick:x:y:index")).next()`
    ; si `< 0.24`, l'unité devient une herbe (`state.herbs += 1`), sinon elle
    part en colis de nourriture comme avant. Même tick + case → même résultat.
    Le total prélevé au gisement ne change pas : `nourriture + herbes = pris`.
    Poids (24 %) dans `AgeOneContent.RARE_GATHER_RATE` (ou constante dédiée).
  - **Stock rare** : `GameState.herbs` (entier), hors snapshots, livré
    directement (pas de colis d'herbe : limite dite).
  - **Guérisseur** : bâtiment `healer` (« Cabane de guérisseur »), Godot seul
    dans `AgeOneContent.DEFINITIONS` : 5 bois, 1 pierre, 3 ticks de chantier,
    `job_capacity = 1`, `required_age = 1`. Règle pure
    `godot/domain/building/healer.gd` (`Healer.treat(state)` appelé au tick
    après `Campfire.burn_wood`) : le premier guérisseur opérationnel et doté
    (ordre canonique des cases) consomme 1 herbe s'il y en a et pose
    `state.healer_treated = 1`, sinon `0` (un seul soin par tick, max +6).
  - **Satisfaction** : `Needs.Inputs.healer_bonus = 6` si `healer_treated`,
    ajouté à la cible comme `fire_bonus` ; `Satisfaction._need_inputs` le lit.
  - **Emploi** : `job_capacity = 1` suffit pour la dotation (`Jobs` passe par
    `JobsAccess.staffing_order`, priorité 2 après nourriture et puits).
  - **Gouverneur** : étape `healer` après `fire` ; veut un guérisseur s'il n'y
    en a pas et qu'au moins une cueillette active existe.
- **Interface** :
  - touche 9 (`main.gd` : ligne `KEY_1..KEY_8` → `KEY_9`, **même ligne**,
    garder 300 lignes) ; `ActionCopy.NO_TOOL_HINT` « 1-9 » ;
  - barre des ressources : compteur « Herbes » (`ResourceBar.items`, vert
    clair) ; `set_values` prend `herbs` (appelants : `main.gd`,
    `toolbar_test.gd`) ;
  - panneau : `InfoCopy.activity_line` guérisseur (« Guérisseur : soigne avec
    1 herbe (+6 satisfaction). » / « Guérisseur : attend des herbes. ») ;
    `InfoPanel._line_color` vert si soin, orange sinon.
- **Rendu** : `BuildingView.SPECS["healer"]` (murs pierre/bois, toit vert,
  petite croix blanche si simple) ; aucun changement de `WorkerView` attendu
  (le guérisseur est un poste doté comme les autres).
- **Fichiers** : `godot/content/age_one_content.gd` (healer + taux rare),
  `godot/domain/building/healer.gd` (neuf), `gathering.gd`, `game_state.gd`,
  `tick.gd`, `needs.gd`, `satisfaction.gd`, `governor.gd`, `building_view.gd`,
  `resource_bar.gd`, `info_copy.gd`, `info_panel.gd`, `action_copy.gd`,
  `main.gd` ; tests `healer_test.gd` et `rare_harvest_test.gd` (neufs),
  `toolbar_test.gd`, `render_test.gd`, `scene_test.gd`, `governor_test.gd`,
  `run.gd`, plus mise à jour ciblée des tests de cueillette qui comptent la
  nourriture au chiffre près (sans assouplir : vérifier le total
  `nourriture + herbes`).
- **Tests prévus** : tirage déterministe (même tick/case = même unité ;
  sur 100 tirages consécutifs, 24 herbes exactement ; herbes hors snapshots) ;
  cueillette : total pris = nourriture livrée + herbes ; guérisseur : coût et
  chantier, dotation, consomme 1 herbe et +6 satisfaction, ne fait rien sans
  herbe, textes et couleurs ; gouverneur : pose un guérisseur ; interface :
  9 outils, 10 boutons, touche 9, compteur Herbes.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (≈ 156 attendus), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0, structure
  verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations attrapées
  (taux rare, déterminisme, consommation d'herbe, bonus de satisfaction),
  capture 1280×800 regardée (guérisseur posé, compteur Herbes, ligne du
  panneau), fiche complétée (temps 2–6), ligne `STATE.md`, commit unique non
  poussé.
- **Limites dites** : herbes livrées directement au stock (pas de porteur) ;
  un seul soin par tick même avec plusieurs guérisseurs ; le gouverneur n'en
  pose qu'un ; pas de sauvegarde.

### Note du plan (boucle du vault)

- **9/10**. Critiques : (1) le tirage doit se faire par unité avec la case et
  le tick, sinon la cueillette change de comportement selon l'ordre des
  postes ; (2) les tests existants qui comptent la nourriture au chiffre près
  vont voir 24 % partir en herbes : dire lesquels et vérifier le total, pas
  retirer l'assertion ; (3) `main.gd` est à 300 lignes, la touche 9 doit tenir
  sur la même ligne ; (4) le panneau et la barre doivent montrer l'herbe,
  sinon l'objet rare est invisible pour le joueur.
- Corrections : tirage par unité `(tick, x, y, unité)`, mise à jour ciblée des
  tests de cueillette listée en pas d'exécution, ligne unique dans `main.gd`,
  compteur Herbes et ligne du panneau prévus. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- À faire avant d'exécuter (état git, tests de départ, oracles, écarts).

## Temps 2 — Vérification du plan

- Branche `features/godot-healer` rebasée sur `features/godot-governor-sustain`
  (`e122131`), plan `2c3e038` ; compte neuf à la place de quatre modulo.
- Tests de départ : `tests/run.gd` → **157 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff (`pnpm run oracle:godot`).
- Source TS relue : `Gathering.produce_gathered_food`, `Needs`, `Satisfaction`,
  `JobsAccess` (priorité 2 après nourriture et puits), `BuildingCatalog`.
- Écarts trouvés :
  - les scénarios d'oracle `tick_test` contiennent des huttes de cueillette :
    la règle Godot des herbes rares change le rendement en nourriture, donc
    les snapshots TS ne peuvent plus tomber juste sans distinguer la règle
    Godot seule ;
  - `ColonyReads.food_supply_per_tick` doit retirer la part d'herbes, sinon le
    gouverneur surestime la nourriture et le village a faim (sonde : 378 ticks
    sans nourriture sur 900) ;
  - `main.gd` est à 300 lignes : la touche 9 tient sur la même ligne.

## Temps 3 — Plan de correction

- **Oracle TS** : `GameState.gather_rare_rate` vaut 24 % par défaut ; dans
  `tick_test._tick_state_from`, les scénarios TS le mettent à `0.0` pour
  comparer les lois portées à l'identique (limite dite). Les herbes rares ont
  leurs propres tests et restent hors snapshots.
- **Gouverneur** : `ColonyReads.food_supply_per_tick` passe par
  `Gathering.expected_food(units, rate)` (plancher de la part nourriture) ;
  visée de nourriture à `population + 2` (`Gaps.food_target`) pour garder un
  stock tampon malgré les herbes.
- **Interface** : police des boutons de la barre à 13 px pour que les neuf
  outils, Route et Annuler tiennent sur 1280 px sans pousser le panneau hors
  écran (constat sur la première capture).

## Temps 4 — Vérification du plan corrigé

- Relecture : `Healer` pur (un soin max, ordre canonique des cases), tirage
  par unité `(tick, case, rang)`, herbes hors snapshots, aucun dialogue ni
  sauvegarde ajouté. Tests de départ relancés : 157 verts.

## Temps 5 — Exécution

- Pas 1 : contenu et règle (`age_one_content.gd` : `RARE_GATHER_RATE`,
  `healer` ; `game_state.gd` : `herbs`, `healer_treated`, `gather_rare_rate` ;
  `gathering.gd` : tirage par unité, `expected_food` ; `healer.gd` neuf ;
  `tick.gd`, `needs.gd`, `satisfaction.gd`).
- Pas 2 : gouverneur et interface (`colony_reads.gd`, `governor_score.gd`
  étape `healer` et `food_target`, `resource_bar.gd` compteur Herbes,
  `toolbar.gd`, `action_copy.gd` « 1-9 », `info_copy.gd`, `info_panel.gd`,
  `building_view.gd` toit vert, `main.gd` touche 9).
- Pas 3 : tests (`healer_test.gd` 3, `rare_harvest_test.gd` 3, `scene_test`
  +1 touche 9, `governor_adaptive_test` +1, `toolbar_test`, `render_test`,
  `goods_delivery_test`, `tick_test`, `governor_test`, `run.gd`).
- Vérifié : `tests/run.gd` → **165 passés, 0 échec**, code 0 (aucune erreur
  de script) ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; `npx eslint
  tools/godot` → 0 ; structure verte (`main.gd` 300 lignes, `governor_score`
  246, `gathering` 214, `healer` 47, `needs` 94, `satisfaction` 82,
  `info_copy` 115 ; toutes fonctions ≤ 60 lignes).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 taux rare `0.24 → 0.0` → échecs (24 herbes, tests de cueillette,
    lecture du gouverneur) ;
  - M2 tirage sans le rang d'unité → 0 herbe sur 100, échec du tirage ;
  - M3 herbe non consommée → échec `healer_test` (herbes restées en stock) ;
  - M4 bonus de soin retiré de `Needs.satisfaction_target` → cible 57 au lieu
    de 63, échec.
- Sonde 900 ticks : gouverneur pose un guérisseur au tour 20 (10,12), herbes
  récoltées puis consommées, plus aucun tick sans nourriture après le
  démarrage, état sain à la fin.
- Capture réelle 1280×800 regardée (`/tmp/healer_shot2.png`) : compteur
  « Herbes 4 », « Cabane de guérisseur — opérationnel », ligne verte
  « Guérisseur : soigne avec 1 herbe (+6 satisfaction). », toit vert et cadre
  ambre sur la cabane près du Centre, boutons « 1 Maison » à
  « 9 Cabane de guérisseur », Route et Échap Annuler tous visibles.
- Limites dites : herbes livrées directement au stock (pas de porteur) ; un
  seul soin par tick même avec plusieurs guérisseurs ; le gouverneur n'en
  pose qu'un ; les scénarios TS coupent la règle rare pour garder la parité ;
  pas de sauvegarde.
- Note du plan : 9/10 puis 10/10 après corrections ; note du résultat : 10/10
  après la correction de la barre d'outils.

## Vérifié

- Tests Godot : **165 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée : guérisseur, herbes, panneau, 9 outils.
- Structure verte ; `npx eslint tools/godot` 0.

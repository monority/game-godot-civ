# Step223 — Godot : feu de camp et rassemblement (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire validée : « ok oui c'est bien » (lot vie
du village : feu de camp et rassemblement). Branche `features/godot-campfire`
(empilée sur `features/godot-pause-animation`, `ce1b86a`), un commit, non
poussé.

## Temps 1 — Plan

- **Constat mesuré** : l'âge 1 s'arrête au Centre. Les habitants sans poste
  font un aller-retour maison↔Centre et les porteurs d'eau/nourriture
  marchent même quand le poste voisin n'a rien à livrer. Rien ne rassemble le
  village et la satisfaction plafonne à 57/100 (nourriture, eau, toit).
- **But** : un feu de camp posable (touche 8), qui brûle du bois, donne un
  bonus de satisfaction et rassemble les habitants sans poste ; un porteur ne
  marche que s'il y a un colis en route.
- **Règle du feu (Godot seule, hors snapshots TS)** :
  - bâtiment `campfire` : 2 bois, `construction_ticks = 1`, `job_capacity = 0`,
    `required_age = 1` ; dans un catalogue séparé `AgeOneContent.DEFINITIONS`,
    lu par `BuildingCatalog` (le catalogue TS `BuildingContent.DEFINITIONS`
    reste intact pour l'oracle) ;
  - `Campfire.burn_wood` (chaque tick, après la production) : brûle 1 bois par
    feu opérationnel, au plus 2 feux allumés (`MAX_LIT_FIRES = 2`) ; le
    compteur `state.campfire_lit` (hors snapshots) garde le résultat du tick ;
  - `Campfire.satisfaction_bonus` = `campfire_lit × 6` (max 12), ajouté à
    `Needs.satisfaction_target` via `Needs.Inputs.fire_bonus` ;
  - gouverneur : étape `fire` après `wood` (pose un feu de camp s'il n'y en a
    pas) ;
  - rendu (aucune règle) : `VillagerPlan.places` (module neuf, extrait de
    `WorkerView`) rassemble les habitants sans poste autour du premier feu
    allumé ; `WorkerView._goods_carrier_trips` suit les colis réels
    (`state.shipments`), plus les postes voisins.
- **Fichiers** : `godot/content/{age_one_content,building_catalog}.gd`,
  `godot/domain/building/campfire.gd`, `godot/render/villager_plan.gd`
  (neufs) ; `building.gd`, `placement.gd`, `price_content.gd`,
  `commands.gd`, `residence.gd`, `tools.gd`, `heating.gd`, `site_progress.gd`,
  `game_state.gd`, `tick.gd`, `needs.gd`, `satisfaction.gd`, `jobs.gd`,
  `jobs_access.gd`, `manoeuvres.gd`, `game_audit.gd`, `site_finder.gd`,
  `governor.gd`, `worker_view.gd`, `building_view.gd`, `toolbar.gd`,
  `info_panel.gd`, `info_copy.gd`, `action_copy.gd`, `main.gd` ; tests
  `campfire_test.gd` (neuf), `toolbar_test`, `render_test`,
  `worker_view_test`, `scene_test`, `governor_test`, `run.gd`.
- **Oracles** : aucune règle de simulation TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (150 attendus), mutations attrappées
  (limite de feux, bonus de satisfaction, étape du gouverneur, rassemblement),
  `--import` 0, `eslint` 0, structure verte, capture 1280×800 regardée, fiche
  et `STATE.md`, commit non poussé.
- **Limites dites** : un seul feu suffit au gouverneur ; le feu ne s'éteint
  l'hiver que par manque de bois (pas de consommation saisonnière) ; pas de
  sauvegarde.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) `BuildingContent.DEFINITIONS` est
  comparé mot pour mot à l'oracle, donc catalogue séparé ; (2) `worker_view.gd`
  est à 296 lignes, extraire `VillagerPlan` pour rester ≤ 300 ; (3) tester
  porteurs sur colis réels et rassemblement ; (4) ne pas toucher aux snapshots
  TS.
- Corrections avant exécution : catalogue `BuildingCatalog`, module
  `VillagerPlan`, tests ciblés. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-campfire` depuis `features/godot-pause-animation`
  (`ce1b86a`).
- Tests de départ : `tests/run.gd` → **145 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Écarts trouvés : le patch initial de `Toolbar.building_tools` ne
  correspondait pas au texte exact ; refait après lecture du fichier ;
  `MAX_VILLAGERS` gardé en alias dans `WorkerView` pour ne pas casser
  `worker_view_test`.

## Temps 3 — Plan de correction

- Catalogue `BuildingCatalog` lu partout (jeu + tests), `Campfire` pur et
  testé, `Needs.fire_bonus`, gouverneur étape `fire`, `VillagerPlan` extrait,
  porteurs sur `state.shipments`.

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; structure : `main.gd` 300 lignes, `worker_view.gd` 282,
  `villager_plan.gd` 54, `campfire.gd` 60 (fonctions ≤ 60).

## Temps 5 — Exécution

- Pas 1 : catalogue et règle du feu (`age_one_content.gd`,
  `building_catalog.gd`, `campfire.gd`, `needs.gd`, `satisfaction.gd`,
  `tick.gd`, `game_state.gd`, lecteurs via `BuildingCatalog`).
- Pas 2 : rendu (`building_view.gd` feu pierre + flamme cône,
  `villager_plan.gd`, `worker_view.gd` rassemblement et porteurs),
  interface (`toolbar.gd`, `info_panel.gd`, `info_copy.gd`, `action_copy.gd`,
  `main.gd` touche 8) et gouverneur (`governor.gd` étape `fire`).
- Pas 3 : tests (`campfire_test.gd` 3, `worker_view_test` +1, `scene_test`
  +1, `toolbar_test`, `render_test`, `governor_test` mis à jour).
- Vérifié : `tests/run.gd` → **150 passés, 0 échec**, code 0 ; `pnpm run
  oracle:godot` → 21 oracles, aucun diff ; `npx eslint tools/godot` → 0.

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées (1 échec chacune) :
  - M1 : `MAX_LIT_FIRES` 2 → 3 → échec `campfire_test` ;
  - M2 : bonus de feu retiré de `Needs.satisfaction_target` → échec ;
  - M3 : gouverneur qui ne veut plus de feu → échec `governor_test` ;
  - M4 : `VillagerPlan` sans feu → échec `worker_view_test`.
- Sonde 400 ticks (temporaire non commitée) : gouverneur pose 4 maisons,
  2 puits, 4 huttes, 1 camp, 1 carrière et 1 feu de camp (`building-6`
  (13,11)) ; fin tick 400 : 16 habitants, satisfaction 100, feu allumé.
- Capture réelle 1280×800 (xvfb, `gl_compatibility`, sonde temporaire) :
  tick 48, 16 habitants, 13 bâtiments, feu (13,11) opérationnel et allumé ;
  barre « 8 Feu de camp » ; zoom regardé : anneau de pierre, flamme orange,
  trois habitants rassemblés autour du feu.
- Limites : voir § Temps 1 ; suite possible : guérisseur et récoltes rares
  (tirage déterministe hash tick+case, poids dans le contenu, stock rare
  séparé hors snapshots).

## Vérifié

- Tests Godot : **150 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée : feu visible, habitants rassemblés, touche 8.
- Structure verte ; `npx eslint tools/godot` 0.

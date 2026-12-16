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

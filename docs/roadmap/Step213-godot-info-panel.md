# Step213 — Godot : panneau d'information (satisfaction, eau, saison, production)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, demande du propriétaire (2026-12-16) : « le panneau d'information
avec pipeline high quality ». Branche `features/godot-info-panel` (empilée sur
`features/godot-production-tick`, `307b038`), un commit, non poussé.

## Temps 1 — Plan

- **But** : un panneau lisible qui montre l'état de la colonie et la raison
  quand un bâtiment ne produit pas.
- **Colonie (toujours visible, mise à jour à chaque tick)** :
  - « Satisfaction : 72/100 (correct) » avec la bande de
    `Satisfaction.satisfaction_palier` (précaire, fragile, correct, prospère) ;
  - « Eau : pression 0/100 (normale) » avec la bande de
    `Water.pressure_level` (normale, tension, crise, grave, critique) ;
  - « Saison : Printemps (23 ticks restants) » avec
    `Season.ticks_left_in_season`.
- **Bâtiment sélectionné (clic gauche sans outil, Échap pour vider)** :
  - titre « Puits — opérationnel » (ou « en chantier », « arrêté ») ;
  - ligne de production lue sur la loi TS `buildingActivity` portée dans
    `Activity` (`godot/domain/building/activity.gd`) :
    - `operational` : « Produit normalement. » (ou « Aucun poste de
      travail. » pour une maison, un dépôt, le Centre) ;
    - `under_construction` : « En chantier (N ticks restants). » ;
    - `no_workers` : « Ne produit pas : aucune main libre. » ;
    - `insufficient_input` : « Ne produit pas : matière ou terrain
      insuffisant. » ;
    - `disconnected` : « Ne produit pas : hors du réseau (route ou Centre). » ;
    - `inactive` : « Ne produit pas : bâtiment arrêté. » ;
    - `no_tools` : « Ne produit pas : pas d'outil. ».
  - sans sélection : « Clique un bâtiment pour voir sa production. »
- **Découpage** :
  - `godot/domain/building/activity.gd` (`Activity.building_activity(state,
    building, decision = null)`) : portage exact de `activity.ts`, une seule
    décision de dotation par appel si non fournie.
  - `godot/ui/info_copy.gd` (`InfoCopy`) : textes purs (bandes, saison,
    ligne d'activité), testables sans écran.
  - `godot/ui/info_panel.gd` (`InfoPanel extends PanelContainer`) :
    `setup()`, `set_colony(state)`, `set_building(state, id)` ; expose
    `colony_lines` et `building_label`/`building_line` pour les tests.
  - `Toolbar` place `info_panel` sous la barre de temps (haut droite) ;
    `main.gd` gère la sélection (cellule → bâtiment), rafraîchit le panneau à
    chaque tick et après chaque changement ; `WorldSignature` sort la
    signature du décor de `main.gd` pour rester sous 300 lignes.
- **Oracles et tests** :
  - `tools/godot/gen-activity-oracle.mjs` → `activity_oracle.json` :
    9 cas (production, aucune main, hors réseau, arrêté, chantier, gisement
    vide, terrain de cueillette vide, gibier hors sol de la hutte, repos faute
    d'outil) ; ajouté à `oracle:godot`.
  - `godot/tests/activity_test.gd` : cas à l'oracle ; `info_panel_test.gd` :
    textes des trois lignes colonies, ligne de bâtiment pour chaque raison,
    sélection puis vidage, mise à jour depuis un état réel.
- **Porte de sortie** : panneau lisible sur capture 1280×800, 9 cas d'activité
  égaux à l'oracle, textes justes, mutations attrapées, structure verte,
  aucune règle d'âge 2 ou 3 ajoutée.
- **Limites connues** : le clic sur un bâtiment n'a pas de surbrillance dans
  le décor (le panneau suffit) ; une seule sélection à la fois ; pas de
  pourcentage de couverture détaillé ni de liste de tous les bâtiments.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) les textes ne doivent pas vivre dans
  `main.gd` ni dans la loi ; (2) la raison doit venir de la même décision de
  dotation que le tick, pas d'un recalcul d'interface ; (3) `main.gd` est à
  284 lignes, la sélection le ferait dépasser ; (4) une capture doit montrer
  le panneau réel.
- Corrections avant exécution : `InfoCopy` (textes purs), `Activity` (loi
  portée et comparée à l'oracle), extraction de `WorldSignature`, capture
  relue. Relecture : **10/10**. Exécution autorisée.

## Temps 2 — Vérification du plan

- Branche `features/godot-info-panel` depuis `features/godot-production-tick`
  (`307b038`), dépôt propre. Tests de départ : **98 passés, 0 échec**, code 0.
- Sources relues : `src/domain/building/activity.ts`, `godot/ui/toolbar.gd`
  (150 lignes), `godot/ui/action_copy.gd`, `godot/main.gd` (284 lignes),
  `godot/domain/building/heating.gd` (vente : `carrier_count`),
  `godot/domain/jobs/jobs.gd` (`staffing_decision`).

## Temps 3 — Plan de correction

- Aucun écart : toutes les dépendances de `building_activity` existent déjà en
  Godot (`Jobs.staffing_decision`, `JobsAccess.village_access_cells`,
  `Network.is_adjacent_to_cells`, `Extraction.projected_extraction`,
  `Logistics.build_map`, `FoodGrounds.post_profile`, `FoodGrounds.ground_in_reach`,
  `Tools.is_resting_for_tools`, `Building.is_active`). `Activity` lira l'état
  tel que le tick le laisse.

## Temps 4 — Vérification du plan corrigé

- `Activity` dans `domain/building` (cite `domain`, `content`) ;
  `InfoCopy` dans `ui` (cite `domain`, `content`) ; `InfoPanel` dans `ui` ;
  `WorldSignature` dans `application` (cite `domain`) ; `main.gd` orchestre
  sans loi. Fichiers ≤ 300 lignes, fonctions ≤ 60 lignes.

## Temps 5 — Exécution

- **E1 — Loi `Activity`** : `godot/domain/building/activity.gd` (64 lignes)
  porte `building_activity(state, building, decision = null)` et
  `_projected_remaining` ; constantes de raisons exportées. Générateur
  `tools/godot/gen-activity-oracle.mjs` (107 lignes) écrit
  `activity_oracle.json` (12 cas : production, aucune main, hors réseau,
  arrêté, chantier, gisement vide, gisement plein, sol de cueillette vide,
  gibier seul sous une hutte, gibier sous un camp de chasseurs, repos faute
  d'outil, hutte hors réseau avant le sol) ; ajouté à `oracle:godot`.
  `godot/tests/activity_test.gd` (63 lignes) compare les 12 cas : **tous égaux
  du premier coup**.
- **E2 — Textes et panneau** : `godot/ui/info_copy.gd` (93 lignes : lignes
  satisfaction, eau, saison, titre de bâtiment, ligne d'activité avec les
  libellés français du TS `staffing.ts` ; un bâtiment sans poste de travail
  affiche « Aucun poste de travail. ») ; `godot/ui/info_panel.gd` (76 lignes :
  trois lignes colonies, séparateur, titre et ligne du bâtiment sélectionné,
  couleur selon la raison) ; `Toolbar` place le panneau sous la barre de temps
  (haut droite) ; `Inspector` (12 lignes) trouve le bâtiment d'une case ;
  `WorldSignature` (19 lignes) sort la signature du décor de `main.gd`
  (285 lignes). `main.gd` : clic gauche sans outil sélectionne le bâtiment de
  la case (case vide : vide la sélection), Échap et changement d'outil vident
  la sélection, le panneau se rafraîchit à chaque tick et après chaque
  changement. Incident de test : le test réglait `active = false` sans
  remettre `status = operational`, le titre restait « en chantier » (comportement
  juste) → test corrigé.
- **E3 — Tests** : `godot/tests/info_panel_test.gd` (125 lignes, 4 tests) :
  lignes colonies (satisfaction 72/40/90, eau 0/60/75/100, saisons 0/29/30/60/95),
  titres et lignes d'activité pour chaque raison, panneau avec sélection réelle
  (puits sans main puis avec une main), `Inspector` et `WorldSignature`.
  Vérifié : **103 passés, 0 échec**, code 0.
- **E4 — Capture et sélection réelle** : capture 1280×800 regardée : en haut à
  droite, sous « Tick 7 · Printemps », le panneau affiche « Satisfaction :
  86/100 (prospère) », « Eau : pression 28/100 (tension) », « Saison :
  Printemps (23 ticks restants) », puis « Aucun bâtiment sélectionné. » et
  l'invite sur deux lignes ; lisible, sans chevauchement avec la carte.
  Sélection vérifiée dans la scène réelle par un clic simulé sous xvfb sur le
  Centre : `_selected_building = colony-center`, panneau « Centre de colonie —
  opérationnel » / « Aucun poste de travail. » ; capture de ce clic regardée.
- **E5 — Mutations** (chacune attrapée, 1 ou 2 échecs, puis restaurée) :
  - M1 `Activity` : chantier ignoré → cas `under_construction_well` échoue ;
  - M2 `Activity` : sol vide ignoré → cas `gathering_hut_game_only` échoue ;
  - M3 `Activity` : poste non doté accepté → oracle + panneau échouent ;
  - M4 `InfoCopy` : bande de satisfaction non traduite → test des lignes
    colonies échoue ;
  - M5 `InfoPanel` : raison toujours « opérationnel » → test du panneau
    échoue ;
  - M6 `Inspector` : ne trouve plus le bâtiment → test de sélection échoue.
  Contrôles après restauration : `pnpm run oracle:godot` → 21 oracles écrits
  (dont `activity_oracle.json`), eslint 0, `--import` 0, **103 passés,
  0 échec**, code 0. Tailles : `main.gd` 285, `toolbar.gd` 162,
  `info_panel.gd` 76, `info_copy.gd` 93, `activity.gd` 64,
  `info_panel_test.gd` 125, `gen-activity-oracle.mjs` 107.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (loi, textes et panneau séparés, `Inspector` et
  `WorldSignature` courts), propreté 2 (aucun texte en dur dans `main.gd`, aucun
  recalcul de règle dans le panneau), cohérence 2 (libellés français repris du
  TS `staffing.ts`, mêmes bandes que les lois), logique 2 (la raison vient de
  la même décision de dotation que le tick, 12 cas oracle égaux), structure 2
  (couches respectées, fichiers et fonctions sous plafond, `main.gd` 285).
- Boucle bornée : un test corrigé (statut du puits arrêté) ; aucune dérive
  d'oracle.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : panneau lisible et testé, 12 cas d'activité égaux à
  l'oracle TS, 103 tests verts, 6 mutations attrapées, aucune règle d'âge 2
  ou 3.
- Reporté, avec raison :
  - Surbrillance du bâtiment sélectionné dans le décor : confort visuel,
    pas nécessaire pour lire le panneau.
  - Liste de tous les bâtiments et de leur état : le clic sur un bâtiment
    suffit pour l'instant.
  - Détail de la couverture (nourriture/eau servie, lits) et compteurs de
    départ : lot de panneau détaillé si le propriétaire le demande.
- Clôture : branche `features/godot-info-panel`, un commit, fiche + STATE.

## Vérifié

- `pnpm run oracle:godot` → 21 oracles écrits (dont `activity_oracle.json`
  neuf, 12 cas).
- `npx eslint tools/godot` → 0.
- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **103 passés, 0 échec**, code 0.
- Mutations locales (6) → 1 ou 2 échecs chacune, puis restaurées et
  **103 passés**.
- Capture 1280×800 des vues réelles regardée : panneau en haut à droite avec
  satisfaction, pression de l'eau, saison et invite de sélection.
- Clic simulé sur le Centre dans la scène réelle (xvfb) : sélection
  `colony-center`, panneau « Centre de colonie — opérationnel » / « Aucun
  poste de travail. », capture regardée.

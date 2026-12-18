# Step227 — Godot : source d'eau naturelle à l'âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « guerisseur +
remplacer source d'eau avec pipeline quality ». Suite du lot guérisseur
(`features/godot-healer`, `8ff8de6`). Branche `features/godot-water-source`
(empilée sur `features/godot-healer`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : remplacer le puits, pour le joueur et le gouverneur, par une
  source d'eau naturelle de l'âge 1 (`waterSource`, « Source d'eau »). Le
  puits reste le type TS inchangé pour les oracles et les scénarios portés.
- **Règles neuves (Godot seul, hors snapshots TS)** :
  - **Source d'eau** dans `AgeOneContent.DEFINITIONS` : 2 bois, 0 pierre,
    1 tick de chantier, 1 emploi, 0 lit, âge 1, sans technologie. Elle rend
    10 eau par tick (même nominal que le puits) et l'envoie au stock par
    `GoodsDelivery` (direct si voisine du Centre, sinon colis et porteur).
  - **Catalogue** : `BuildingCatalog.age_one_tools()` remplace `well` par
    `waterSource` à la même position : la touche 4 devient la source, les
    neuf outils et leurs touches (1–9) ne bougent pas. `BuildingContent` et
    `well` restent intacts pour l'oracle de contenu.
  - **Loi de l'eau** : `Production.is_water_post(type)` reconnaît `well` et
    `waterSource` ; `water_production_per_tick` et `produce_water` passent
    par lui. `Jobs` (réserve hydrique, ordre ordinaire) et `JobsAccess`
    (priorité eau après la nourriture) aussi. `ColonyReads.water_per_tick`
    et `planned_water_per_tick` comptent les deux types : un puits déjà posé
    reste lu.
  - **Gouverneur** : étape `water` posée avec `waterSource` ; le score eau
    vaut pour `waterSource` et `well` ; aucun puits n'est posé par le
    gouverneur.
  - **Rendu** : `BuildingView.SPECS["waterSource"]` : bassin d'eau bleu
    (cylindre bas, sans toit), distinct du puits gris à toit de bois.
  - **Interface** : bouton « 4 Source d'eau » (prix « 2 bois ») ; le titre et
    la ligne d'activité restent les textes génériques du catalogue.
- **Fichiers** : `godot/content/age_one_content.gd`,
  `godot/content/building_catalog.gd`, `godot/domain/production/production.gd`,
  `godot/domain/jobs/jobs.gd`, `godot/domain/jobs/jobs_access.gd`,
  `godot/application/governor/colony_reads.gd`,
  `godot/application/governor/governor_score.gd`,
  `godot/render/building_view.gd` ; tests `water_source_test.gd` (neuf),
  `toolbar_test.gd`, `render_test.gd`, `tick_test.gd`, `governor_test.gd`,
  `governor_adaptive_test.gd`, `scene_test.gd`, `run.gd`.
- **Tests prévus** : catalogue (source à la place du puits, 9 outils, puits
  toujours connu du catalogue), pose (2 bois débités, chantier 1 tick),
  dotation prioritaire de l'eau, production de 10 eau/tick et lecture par
  `ColonyReads`, gouverneur qui pose une source à l'étape eau et pas de
  second poste, textes (prix, pose, titre), touche 4 et bouton dans la
  scène, rendu du bassin, scénario joueur de `tick_test` avec la source.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff ; les
  scénarios TS gardent le puits (`BuildingContent.DEFINITIONS` et
  `Production` lisent `well` comme avant).
- **Porte de sortie** : tests Godot verts (≈ 173 attendus), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0, structure
  verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations attrapées (outil
  remplacé, production d'eau de la source, priorité de dotation, score eau
  du gouverneur), capture 1280×800 regardée (source bleue, bouton
  « 4 Source d'eau », panneau lisible), fiche complétée (temps 2–6), ligne
  `STATE.md`, commit unique non poussé.
- **Limites dites** : le puits TS reste posable par programme et par les
  tests d'oracle mais n'est plus un outil du joueur ni un choix du
  gouverneur ; pas de vraie rivière sur la carte ; une source suffit pour
  dix habitants ; pas de sauvegarde.

### Note du plan (boucle du vault)

- **9/10**. Critiques : (1) ne pas casser les oracles qui utilisent le puits
  — le puits reste dans le catalogue TS et la loi de l'eau doit lire les deux
  types ; (2) remplacer le puits à la même position dans les outils (touche 4)
  pour garder neuf outils et une barre lisible sur 1280 px ; (3) la réserve
  hydrique et la dotation prioritaire doivent reconnaître la source, sinon
  famine d'eau en crise ; (4) capture obligatoire pour vérifier bouton,
  bassin et panneau.
- Corrections : remplacement en place dans `age_one_tools`, lecture commune
  `Production.is_water_post` dans `Production`, `Jobs`, `JobsAccess` et
  `ColonyReads`, test dédié sur la réserve hydrique, capture prévue.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- À faire avant d'exécuter (état git, tests de départ, oracles, écarts).

## Temps 2 — Vérification du plan

- Branche `features/godot-water-source` depuis `features/godot-healer`
  (`8ff8de6`).
- Tests de départ : `tests/run.gd` → **165 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff (`pnpm run oracle:godot`).
- Source lue : `Production.produce_water` et `water_production_per_tick`
  filtraient `well` ; `Jobs` et `JobsAccess` aussi ; `ColonyReads` comptait
  `well` ; `BuildingCatalog.age_one_tools` listait le catalogue TS tel quel.
- Écarts trouvés :
  - le puits est utilisé par les scénarios d'oracle (`tick_test`, `goods`),
    donc il doit rester producteur et lisible ;
  - `BuildingContent.DEFINITIONS` est comparé mot pour mot : la source doit
    rester dans `AgeOneContent` et le remplacement se faire dans
    `BuildingCatalog.age_one_tools` ;
  - la barre d'outils est déjà au maximum sur 1280 px avec neuf outils :
    remplacer le puits **à la même position** (touche 4) garde la mise en
    page ;
  - la réserve hydrique et la dotation prioritaire doivent reconnaître la
    source, sinon l'eau manque en crise.

## Temps 3 — Plan de correction

- Lecture commune `Production.is_water_post(type)` pour `well` et
  `waterSource` dans `Production`, `Jobs`, `JobsAccess`, `ColonyReads`.
- Remplacement en place du puits dans `age_one_tools` (touche 4), puits
  toujours connu du catalogue.
- `BuildingView.SPECS["waterSource"]` : bassin bleu sans toit.
- Tests existants qui attendaient `well` comme choix du gouverneur ou outil
  mis à jour vers `waterSource` ; les tests de livraison et d'oracle gardent
  `well` pour vérifier la compatibilité TS.

## Temps 4 — Vérification du plan corrigé

- Relecture : aucun oracle modifié, neuf outils et touches inchangés, deux
  types d'eau lus par les mêmes fonctions, gouverneur limité à un poste d'eau
  par besoin. Tests de départ relancés : 165 verts.

## Temps 5 — Exécution

- Pas 1 : contenu et catalogue (`age_one_content.gd` : `waterSource` ;
  `building_catalog.gd` : remplacement en place du puits).
- Pas 2 : loi de l'eau et gouverneur (`production.gd` : `is_water_post`,
  production et attente d'eau ; `jobs.gd`, `jobs_access.gd`, `colony_reads.gd` ;
  `governor_score.gd` : action et score eau pour `waterSource`).
- Pas 3 : rendu (`building_view.gd` bassin bleu) et tests
  (`water_source_test.gd` 4 : catalogue, pose et production, source + puits,
  dotation prioritaire et réserve hydrique ; `toolbar_test`, `scene_test` +1
  touche 4, `tick_test` scénario joueur, `governor_test`,
  `governor_adaptive_test`, `render_test`, `run.gd`).
- Vérifié : `tests/run.gd` → **170 passés, 0 échec**, code 0 (aucune erreur
  de script) ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; `npx eslint
  tools/godot` → 0 ; structure verte (`age_one_content` 31 lignes,
  `building_catalog` 37, `production` 123, `jobs` 131, `jobs_access` 55,
  `colony_reads` 116, `governor_score` 246, `building_view` 280,
  `water_source_test` 128 ; toutes fonctions ≤ 60 lignes).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 remplacement d'outil retiré → touches 4/8/9 et liste des outils en
    échec ;
  - M2 source non productrice (`is_water_post` sans `waterSource`) → lecture
    d'eau à 0, scénario joueur et village en échec ;
  - M3 priorité eau perdue dans `JobsAccess` → la source perd la main contre
    le guérisseur, échec ;
  - M4 score eau du gouverneur sans `waterSource` → deuxième tour « housing »
    au lieu d'eau, échec.
- Sonde 400 ticks : gouverneur pose une source d'eau au tour 2
  (`waterSource`), fin : 8 habitants, 1 source, 0 puits, 1 guérisseur, eau
  positive, audit sain.
- Capture réelle 1280×800 regardée (`/tmp/water_source_shot.png`) : bassin
  bleu sélectionné près du Centre, bouton « 4 Source d'eau », barre
  « Eau 20 », panneau « Source d'eau — opérationnel » / « Opérationnel »,
  neuf outils, Route et Échap Annuler visibles.
- Limites dites : le puits TS reste posable par programme et par les tests ;
  pas de vraie rivière sur la carte ; une seule source suffit pour dix
  habitants ; pas de sauvegarde.
- Note du plan : 9/10 puis 10/10 après corrections ; note du résultat : 10/10.

## Vérifié

- Tests Godot : **170 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée : source bleue, bouton 4, panneau, eau au stock.
- Structure verte ; `npx eslint tools/godot` 0.

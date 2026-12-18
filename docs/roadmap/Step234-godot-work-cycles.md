# Step234 — Godot : liste des actions et socle des cycles de travail, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : lister toutes les actions possibles des habitants,
et poser le système où le bûcheron va sur le bois, prélève 1, 2, 3 unités,
puis rentre au stock ; de même pour la cueillette. Pas d'animation détaillée
pour l'instant. Branche `features/godot-work-cycles` (empilée sur
`features/godot-marker-models`, `76ee936`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : aucun habitant n'est visible sur le bois ou la cueillette ;
  les postes de gisement produisent au tick sans état d'action ni trajet. Les
  seuls jetons de production sont les colis d'eau/nourriture et l'ouvrier de
  chantier.
- **Objectif** :
  - écrire la liste complète des actions des habitants à l'âge 1 dans
    `docs/design/age1-villager-actions.md` (acteur, déclencheur, cible,
    étapes, charge, état d'avancement, questions ouvertes) ;
  - poser un cycle de travail déterministe par poste de gisement :
    `idle → to_work → harvest → return`, une unité par tick, charge de 3,
    ciblage du gisement le plus fourni à portée (à égalité le plus proche
    puis l'ordre canonique), arrêt propre si le poste s'arrête ou disparaît ;
  - afficher le cycle dans `WorkCycleView` (enfant de `WorkerView`), avec sac
    coloré selon la charge, jeton sur la case de ressource, pause figée ;
  - ne pas toucher aux lois de stock ni aux gisements : les oracles TS restent
    la référence de production. La bascule économique (débiter le gisement
    et créditer le stock à l'arrivée) demande un réglage de cadence et fera
    l'objet d'un lot suivant.
- **Fichiers** : `godot/domain/labor/work_cycles.gd` (neuf),
  `godot/render/work_cycle_view.gd` (neuf), `godot/domain/simulation/game_state.gd`,
  `godot/domain/simulation/tick.gd`, `godot/render/worker_view.gd`,
  `godot/render/person_mesh.gd`, `godot/tests/work_cycles_test.gd` (neuf),
  `godot/tests/work_cycle_view_test.gd` (neuf), `godot/tests/run.gd`,
  `docs/design/age1-villager-actions.md` (neuf), fiche, `docs/STATE.md`.
- **Tests prévus** : trajet, prélèvement 1, 2, 3, retour et second voyage ;
  ciblage cueillette/chasse/carrière sans mélanger les sols ; changement de
  cible quand la case se vide ; retrait si le poste perd sa main ou disparaît ;
  appel par le tick sans toucher stock ni gisement ; vue (jeton sur la case,
  sac, retour, pause) et hôte dans `WorkerView`.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests verts, `--import` 0, oracles sans diff, eslint
  0, structure verte (≤ 300 lignes, ≤ 60/fonction), 4 mutations attrapées puis
  restaurées, capture 1280 × 800 regardée, fiche, `STATE.md`, commit unique
  non poussé.
- **Limites dites** : socle d'action et de rendu d'abord ; stocks, gisements
  et oracles inchangés ; charge 3 unique pour tous les métiers ; pas
  d'animation détaillée.

## Temps 2 — Vérification du plan

- Branche `features/godot-work-cycles` depuis `features/godot-marker-models`
  (`76ee936`), arbre propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **185 passés, 0 échec**, code 0.
- Sources lues : `production.gd`, `gathering.gd`, `extraction.gd`,
  `food_grounds.gd`, `goods_delivery.gd`, `tick.gd`, `game_state.gd`,
  `worker_view.gd`, `villager_plan.gd`, `walk_route.gd`, `person_mesh.gd`,
  `building.gd`, `tools.gd`, `worker_view_test.gd`, `tick_test.gd`.
- Écarts relevés pendant l'exécution : cible de chasse hors portée 2 dans le
  test (corrigé en rapprochant le camp) ; décalage d'un tick dans le
  décompte du test (5 avances pour 1 unité, pas 6) ; fonction de test sans
  retour explicite en GDScript ; jeton recréé après changement de signature
  dans la vue (relu depuis `worker_tokens`).

## Temps 3 — Plan de correction

- Aucune règle TS ni oracle modifié. Le cycle ne touche pas aux gisements :
  `WorkCycles.advance` écrit seulement `state.worker_cycles` (hors snapshots).
- Le test de vue relit le jeton après reconstruction ; la fonction d'aide du
  test rend toujours une valeur.

## Temps 4 — Vérification du plan corrigé

- Aucune règle de production modifiée ; `GameState` gagne un champ hors
  snapshots ; `WorkCycles` 208 lignes, `WorkCycleView` 100,
  `work_cycles_test` 126, `work_cycle_view_test` 78 ; fonctions ≤ 60.
- Les tests d'équilibre et de gouverneur restent inchangés et doivent rester
  verts (le tick appelle `WorkCycles.advance` en fin de tick).

## Temps 5 — Exécution

- `godot --headless --path godot --import` : code 0.
- `tests/run.gd` : **191 passés, 0 échec**, code 0, 0 `SCRIPT ERROR` ;
  seule erreur attendue `ERROR: type de batiment inconnu : inconnu`.
- `pnpm run oracle:godot` : 21 oracles, aucun diff.
- `npx eslint tools/godot` : 0, code 0.
- 4 mutations attrapées puis restaurées :
  1. charge à 2 au lieu de 3 → tests du cycle rouge (189/2) ;
  2. cueillette qui prend le gibier (garde de nature retirée) → test de
     ciblage rouge (190/1) ;
  3. tick sans appel à `WorkCycles.advance` → test d'intégration rouge
     (190/1) ;
  4. jeton toujours sans sac (nature de charge ignorée) → test de vue rouge
     (190/1).
- Capture 1280 × 800 regardée (`/tmp/work_cycles_after.png`) : village
  autour du Centre avec le camp de bûcherons, la hutte de cueillette et les
  jetons de travail sur les cases de ressource.

## Temps 6 — Résultat

- La liste des actions est écrite ; le socle des cycles de travail est en
  place pour la cueillette, la chasse, le bois et la pierre : trajet du
  Centre à la case, prélèvement d'une unité par tick jusqu'à 3, retour au
  Centre, nouveau voyage, ciblage déterministe, arrêt propre, jetons visibles
  avec sac selon la charge, pause figée.
- Limites dites : les stocks et gisements suivent encore les lois du tick
  (oracles intacts) ; la bascule économique et le réglage des cadences sont
  le lot suivant ; pas d'animation détaillée.
- Commit unique sur `features/godot-work-cycles`, non poussé.

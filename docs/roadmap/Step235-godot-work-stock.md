# Step235 — Godot : récolte réelle des cycles de travail (stocks et gisements), âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : brancher le système de déplacement et de récolte des
habitants sur les vrais stocks (le bûcheron prélève ses unités sur le bois,
rentre avec sa charge ; pareil pour la cueillette). Branche
`features/godot-work-stock` (empilée sur `features/godot-work-cycles`,
`1be5fc3`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : le lot Step234 affichait les cycles `idle → to_work →
  harvest → return` mais ne touchait ni aux gisements ni aux stocks ; les
  lois `Extraction` et `Gathering` produisaient encore au tick.
- **Objectif** :
  - débiter le gisement et créditer le stock à chaque récolte quand
    `GameState.work_cycles_take_stock` est vrai (vrai dans `GameOpening.build`,
    faux par défaut pour garder les oracles TS sans diff) ;
  - couper les lois directes `Extraction.produce_wood/produce_stone` et
    `Gathering.produce_gathered_food` quand ce drapeau est vrai ;
  - garder le débit utile d'avant avec `HARVEST_TICKS_PER_TRIP = 8` et un
    rendement par récolte qui compense le trajet poste ↔ cible ;
  - compter les herbes rares avec le tirage déterministe par unité
    (`Gathering.roll_rare`) et les créditer;
  - faire abandonner au gouverneur un poste de nourriture dont la portée
    garde moins d'une récolte nominale, pour éviter les restes à 1–4 unités ;
  - afficher le trajet poste ↔ ressource (et non Centre ↔ ressource).
- **Fichiers** : `godot/domain/labor/work_stock.gd` (neuf),
  `godot/domain/labor/work_cycles.gd`,
  `godot/domain/simulation/game_state.gd`, `godot/application/game_opening.gd`,
  `godot/domain/production/extraction.gd`,
  `godot/domain/production/gathering.gd`,
  `godot/application/governor/governor_score.gd`,
  `godot/render/work_cycle_view.gd`, `godot/tests/work_cycles_test.gd`,
  `docs/design/age1-villager-actions.md`, fiche, `docs/STATE.md`.
- **Tests prévus** : bois prélevé 24 au gisement et crédité au stock, retour
  qui vide la charge ; cueillette avec ou sans herbes ; lois directes
  coupées ; ouverture réelle qui active le drapeau ; gouverneur qui tient
  900 ticks sans famine.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests verts, `--import` 0, oracles sans diff, eslint
  0, structure verte (≤ 300 lignes, ≤ 60/fonction), 4 mutations attrapées puis
  restaurées, capture 1280 × 800 regardée, fiche, `STATE.md`, commit unique
  non poussé.
- **Limites dites** : pas d'animation détaillée ; charge unique de 8 récoltes
  par métier avec part de trajet ; dépôt au poste (stock crédité à chaque
  récolte) ; l'action « puiser l'eau » reste partielle.

## Temps 2 — Vérification du plan

- Branche `features/godot-work-stock` depuis `features/godot-work-cycles`
  (`1be5fc3`), arbre propre hors bilan non suivi.
- Tests de départ : **191 passés, 0 échec**, code 0.
- Sources lues : `work_cycles.gd`, `gathering.gd`, `extraction.gd`,
  `food_grounds.gd`, `storage.gd`, `goods_delivery.gd`, `game_opening.gd`,
  `game_state.gd`, `governor_score.gd`, `colony_reads.gd`,
  `work_cycle_view.gd`, `work_cycles_test.gd`, `governor_adaptive_test.gd`.
- Écarts relevés pendant l'exécution : la première version créditait au
  retour du poste ; avec un départ à 0 nourriture, le gouverneur restait
  plusieurs ticks sans nourriture puis bouclait sur des restes de terre à
  1–4 unités ; corrigé par crédit à chaque récolte, rendement compensé et
  seuil d'abandon du poste de nourriture.

## Temps 3 — Plan de correction

- `WorkStock.harvest` prélève `min(rendement, remaining)`, débite le
  gisement, répartit nourriture/herbes rares, remplit la charge et crédite le
  stock (plafonné) ; `WorkStock.unload` vide la charge au retour.
- `WorkStock.harvest_yield` ajoute `2 × distance` au trajet de 8 récoltes :
  cueillette 8/tick, chasse 12/tick, bois 2/tick, pierre 2/tick en moyenne
  sur un voyage complet (arrondi supérieur).
- `GovernorScore._dead_food_post` abandonne un poste de nourriture dont la
  portée garde moins d'une récolte nominale.

## Temps 4 — Vérification du plan corrigé

- `work_cycles.gd` 216 lignes, `work_stock.gd` 80,
  `work_cycles_test.gd` 205 ; fonctions ≤ 60.
- Les 21 oracles restent générés avec `work_cycles_take_stock = false` :
  aucune fixture ne change.

## Temps 5 — Exécution

- `godot --headless --path godot --import` : code 0.
- `tests/run.gd` : **195 passés, 0 échec**, code 0, 0 `SCRIPT ERROR` ; seule
  erreur attendue `ERROR: type de batiment inconnu : inconnu`.
- `pnpm run oracle:godot` : 21 oracles, aucun diff.
- `npx eslint tools/godot` : 0, code 0.
- 4 mutations attrapées puis restaurées :
  1. gisement non débité (`deposit.remaining -= amount` retiré) → 3 échecs
     (gouvernor et bois) ;
  2. herbes non créditées (`state.herbs += 0`) → 1 échec (cueillette) ;
  3. rendement sans part de trajet → 11 échecs (dont capacité 24/16) ;
  4. loi directe de cueillette non coupée → 4 échecs (loi directe).
- Capture 1280 × 800 regardée (`~/scratch/builds/nova/shots/shot-0001.png`,
  `shot-0003.png`, `shot-0005.png`) avec gouverneur actif à 4× : au tick 36,
  nourriture 169, herbes 101, bois 51, pierre 46 ; au tick 42, nourriture
  168, herbes 116, bois 72, pierre 64 ; les compteurs montent avec les
  cycles, les jetons de travail sont sur les cases de ressource et la barre
  des ressources reste lisible.

## Temps 6 — Résultat

- Les cycles de travail sont maintenant la vraie récolte de l'âge 1 : le
  bûcheron prélève 3 bois par tick sur le gisement voisin, remplit sa charge
  de 8 récoltes, rentre au poste et repart ; la cueillette, la chasse et la
  carrière suivent le même modèle ; les herbes rares sont comptées et
  créditées ; les lois directes ne doublent plus la production.
- Le gouverneur tient 8 habitants sur 900 ticks sans famine et abandonne les
  postes de nourriture presque épuisés.
- Limites dites : pas d'animation détaillée ; dépôt au poste ; charge unique
  par métier ; « puiser l'eau » reste partiel.
- Commit unique sur `features/godot-work-stock`, non poussé.

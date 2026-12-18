# Step243 — Godot : finitions de qualité, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle du vault. Focus âge 1
uniquement. Demande du propriétaire (2026-12-18), citée : « finition de
qualité ». Branche `features/godot-age1-finish` (empilée sur
`features/godot-age1-quality`, `cba82fb`), un commit, non poussé.

## Temps 1 — Plan

- **État de départ** : `HEAD = cba82fb`, arbre propre (note de reprise locale
  hors dépôt), 230 tests verts, 21 oracles sans diff, eslint 0.
- **Objectif** : trois finitions ciblées, sans changer les règles TS ni les
  oracles.
  1. **Découper `worker_view.gd`** (295 lignes, limite 300) : extraire dans un
     module de rendu neuf `WorkerPlan` (`godot/render/worker_plan.gd`) la
     lecture pure des listes de jetons : `manned_sites`, `carrier_trips`
     (chauffage puis porteur du feu), `goods_trips`, `signature`. `WorkerView`
     garde la création, la pose et l'animation des jetons. Aucun changement
     d'affichage.
  2. **Dire l'attente au gisement dans le panneau** : en mode économique,
     quand un bûcheron ou un carrier ne peut plus prélever (stock matériaux au
     plafond), le cycle reste en phase `harvest` sans progresser. Une seule
     loi le dit : `WorkCycles.waiting_at_deposit(state, cycle)` (mode
     économique, phase `harvest`, nature `wood` ou `stone`, place libre nulle
     via `WorkStock.material_room`, rendue publique). `ColonyInventory` expose
     `waiting` dans la ligne du cycle ; `InventoryCopy` écrit « attend au
     gisement (stock plein) » (panneau Inventaire et panneau d'information
     d'un habitant cliqué). Nourriture, eau et mode affichage inchangés.
  3. **Route pour le porteur du feu** : `FireSupply` lit
     `ConstructionTravel.travel_ticks` pour l'aller et le retour, comme le
     portage des matériaux (2 cases par tick sur une route reliée au Centre,
     sinon 1 case par tick). Le helper `_distance` est retiré. Débit, charge
     et nombre de porteurs inchangés.
- **Fichiers** :
  - `godot/render/worker_plan.gd` (neuf) : lectures pures des jetons.
  - `godot/render/worker_view.gd` : lit `WorkerPlan`.
  - `godot/domain/labor/work_stock.gd` : `material_room` publique.
  - `godot/domain/labor/work_cycles.gd` : `waiting_at_deposit`.
  - `godot/domain/building/fire_supply.gd` : trajet par
    `ConstructionTravel.travel_ticks`, doc à jour.
  - `godot/application/queries/colony_inventory.gd` : champ `waiting`.
  - `godot/ui/inventory_copy.gd` : libellé d'attente.
  - `godot/tests/stock_room_test.gd`, `godot/tests/fire_upkeep_test.gd` :
    tests neufs.
  - `docs/design/age1-villager-actions.md`, `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. `stock_room_test.gd` : sur un cycle réel de bûcheron bloqué stock plein,
     la ligne `ColonyInventory` porte `waiting = true` et `InventoryCopy`
     écrit « Bûcheron — attend au gisement (stock plein) · sac vide » ;
     l'eau, la cueillette au plafond et le mode affichage gardent
     `waiting = false` et le libellé nominal.
  2. `fire_upkeep_test.gd` : avec une route entre le Centre et le feu, la
     livraison arrive au 2ᵉ tick (au lieu du 3ᵉ sans route), le retour prend
     un tick et le second voyage part au 3ᵉ tick ; un feu sans route garde
     2 ticks à l'aller.
- **Commande de vérification** : `godot --headless --path godot --import` ;
  `timeout 240 godot --headless --path godot --script res://tests/run.gd` ;
  `pnpm run oracle:godot` ; `npx eslint tools/godot` ; structure (≤ 300
  lignes/fichier, ≤ 60 lignes/fonction) ; 4 mutations ; sonde 400 / 1800
  ticks.
- **Porte de sortie** : 232 tests verts (230 + 2), `--import` 0, 21 oracles
  sans diff, eslint 0, structure verte (`worker_view.gd` sous 300 avec marge,
  `worker_plan.gd` ≤ 300), 4 mutations attrapées puis restaurées, sonde
  inchangée (non-régression), fiche et `STATE.md` à jour, commit unique non
  poussé.
- **Limites dites** :
  - changement d'affichage limité à un texte de panneau (condition stock
    plein) : pas de capture, la ligne est vérifiée par test ;
  - l'attente est dite sur la ligne de l'habitant (panneau Inventaire et
    habitant cliqué), pas sur la ligne du bâtiment poste ;
  - la route change la durée des trajets du feu, pas le débit de bois ;
  - un seul porteur pour tous les feux (inchangé).
- **Questions ouvertes** : aucune bloquante.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 2, propreté 2, cohérence 2, logique 2,
  structure 1). Critiques : (1) `WorkerPlan` doit rester un module pur de
  lectures (pas un fourre-tout de rendu) et `WorkerView` ne doit garder que
  les jetons ; (2) la condition d'attente ne doit pas être recalculée dans
  l'interface : une seule loi `WorkCycles.waiting_at_deposit`, testée sur un
  cycle réel, et non un drapeau posé à la main ; (3) `waiting` doit être faux
  en mode affichage, pour la nourriture et pour l'eau (pas de faux positif au
  plafond) ; (4) le porteur du feu doit lire la même loi de trajet
  (`ConstructionTravel.travel_ticks`) que le portage des matériaux, pas une
  distance recopiée ; (5) chaque finition doit avoir sa mutation.
- Corrections au plan : `WorkStock.material_room` rendue publique et lue par
  `WorkCycles.waiting_at_deposit` ; le test d'attente couvre les quatre cas
  (bois, pierre, cueillette, mode affichage) ; le test de route vérifie
  l'aller, le retour et le second départ ; les mutations visent
  `WorkerView`/`WorkerPlan`, `waiting_at_deposit`, `InventoryCopy` et
  `FireSupply`.
- Seconde note : **10/10**.

## Temps 2 — Vérification du plan

- État git : branche `features/godot-age1-finish` créée depuis `cba82fb`,
  arbre propre.
- Tests de départ : `timeout 240 godot --headless --path godot --script
  res://tests/run.gd` → **230 passés, 0 échec** (code 0).
- Contexte relu : `WorkerView` (295 l.), `WorkStock` (`_material_room`),
  `WorkCycles` (`PHASE_HARVEST`, `_harvest`), `FireSupply` (`_distance`),
  `ColonyInventory._worker_row`, `InventoryCopy._worker_line`,
  `ConstructionTravel.travel_ticks` et son test de route, `fire_upkeep_test`.
- Écarts relevés : aucun bloquant. Précision : `WorkViewer._worker_row` prend
  l'état en paramètre pour lire la loi d'attente ; le fichier de test de
  structure interdit déjà les imports montants, `WorkerPlan` reste dans
  `render` et lit `domain` (autorisé).

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précisions intégrées au plan ci-dessus :
  `_worker_row(state, cycle)` ; `waiting` limité à `wood`/`stone` et au mode
  économique ; mutation `FireSupply` sur la distance Manhattan restaurée.

## Temps 4 — Vérification du plan corrigé

- Plan relu : cohérent avec l'architecture (sens unique
  `ui -> render -> application -> domain -> content`), aucune règle TS
  touchée, aucun affichage déplacé.
- Tests de départ relancés : 230 verts, 0 échec.
- Feu vert pour l'exécution.

## Temps 5 — Exécution

1. `godot/render/worker_plan.gd` (neuf, 87 l.) : `manned_sites`,
   `carrier_trips`, `goods_trips`, `signature`. `worker_view.gd` passe de 295
   à 217 lignes et lit `WorkerPlan` ; aucun comportement ni rendu changé.
2. `WorkStock.material_room` publique ; `WorkCycles.waiting_at_deposit` ;
   `ColonyInventory._worker_row(state, cycle)` expose `waiting` ;
   `InventoryCopy` écrit « attend au gisement (stock plein) ».
3. `FireSupply` : `ConstructionTravel.travel_ticks` à l'aller et au retour ;
   `_distance` retiré, doc du module à jour.
4. Tests : `stock_room_test.gd` (+1 : ligne d'attente réelle, reprise, faux
   pour la cueillette et le mode affichage), `fire_upkeep_test.gd` (+1 :
   route Centre ↔ feu, livraison au 2ᵉ tick, retour et second départ).
5. Documentation : `docs/design/age1-villager-actions.md`, `docs/STATE.md`,
   cette fiche.

## Temps 6 — Résultat

- **Tests** : `timeout 240 godot --headless --path godot --script
  res://tests/run.gd` → **232 passés, 0 échec** (230 + 2), code 0.
- **Import** : `godot --headless --path godot --import` → 0 erreur.
- **Oracles** : `pnpm run oracle:godot` → 21 fichiers sans diff.
- **Lint** : `npx eslint tools/godot` → 0.
- **Structure** : verte (`worker_view` 217 l., `worker_plan` 87, `work_cycles`
  265, `fire_supply` 130, `inventory_copy` 204, `colony_inventory` 166,
  `stock_room_test` 141, `fire_upkeep_test` 174 ; fonctions ≤ 60).
- **Mutations** (attrapées puis restaurées) : `WorkerPlan` sans porteur du
  feu (231 / 1) ; `waiting_at_deposit` toujours faux (231 / 1) ; libellé
  d'attente retiré (231 / 1) ; porteur du feu sans route (229 / 3).
- **Sonde** (ouverture réelle + gouverneur, non-régression) : 400 ticks →
  pop 8, nourriture 546, eau 584, bois 207, pierre 300, satisfaction 100,
  feu allumé 381 ticks, sec 9 (démarrage), automne sec 0, audit sain ;
  1800 ticks → pop 8, bois 75, pierre 300, feu allumé 1781 ticks, automne
  sec 0. Identique à Step242.
- **Aucune capture** : seul un texte de panneau change (condition stock
  plein), vérifié par test ; aucun décor ni disposition modifié.
- **Résultat (boucle du vault)** : **10/10** (élégance 2, propreté 2,
  cohérence 2, logique 2, structure 2).
- **Limites dites** : attente dite sur la ligne de l'habitant (Inventaire et
  habitant cliqué), pas sur la ligne du bâtiment poste ; la route change la
  durée des trajets du feu, pas le débit de bois ; un seul porteur pour tous
  les feux.
- **Commit** : `features/godot-age1-finish`, un commit, non poussé.

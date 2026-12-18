# Step242 — Godot : feu tenu toute l'année, récolte sans gaspillage et nettoyage du code, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle du vault. Focus âge 1
uniquement. Demande du propriétaire (2026-12-18), citée : « améliorons les
mécaniques existantes et le code. Il faut que le code soit parfait. » Branche
`features/godot-age1-quality` (empilée sur `features/godot-campfire-upkeep`,
`707e60c`), un commit, non poussé.

## Temps 1 — Plan

- **Audit mesuré avant le lot** (sonde ouverture réelle + gouverneur, 3600 ticks) :
  - le feu de camp est sec 34 ticks sur 400 (10 ticks par automne environ) :
    en automne, le porteur de chauffage prend la seule main libre et la
    réserve de 12 bûches ne couvre pas les 20 ticks de la saison ;
  - en mode économique, un cycle de bûcheron ou de carrier prélève le gisement
    même quand le stock matériaux est au plafond (300) : le trop-plein est
    perdu par `Storage.clamp_stocks`. Tous les gisements de bois sont épuisés
    au tick 1515, la population tombe sous 8 au tick 2116 puis à 3 ;
  - défauts de code relevés : `Campfire.is_lit(_state, building)` garde un
    paramètre inutilisé et trois parcours triés recopient la même sélection ;
    `VillagerPlan.campfire_cell` refait le premier feu allumé ;
    `Heating.posted_hands` et `FireSupply._free_hands` recopient le calcul des
    mains libres ; `WorkerView._colony_center_cell` double
    `ConstructionTravel.colony_center_cell` ; `SiteMaterials.can_take` n'est
    appelé nulle part ; `GameAudit` ne vérifie ni la réserve du feu ni les
    trajets du porteur du feu ; `FireSupply` garde des phases en chaîne nue.
- **Objectif** :
  1. **Feu tenu toute l'année** : `Campfire.RESERVE_CAPACITY = 24` couvre la
     saison d'automne (20 ticks) pendant laquelle le porteur de chauffage
     prend la dernière main. Porteur et débit inchangés (6 bûches par voyage,
     1 bûche/tick, 1 porteur).
  2. **Récolte sans gaspillage** (mode économique `work_cycles_take_stock`,
     Godot seul) : pour le bois et la pierre, `WorkStock.harvest` borne le
     prélèvement à la place libre du stock matériaux
     (`Storage.material_capacity`). Stock plein : le gisement n'est pas
     débité et la charge ne grandit pas. Place partielle : prélèvement
     partiel. Place libérée : le cycle reprend au tick suivant. La nourriture
     repousse et l'eau ne s'épuise pas : elles gardent la règle actuelle.
  3. **Nettoyage du code** (mêmes comportements) :
     - `Campfire` : `lit_fires(state)` (feux actifs avec réserve ≥ 1, ordre des
       identifiants, plafond `MAX_LIT_FIRES`) partagé par `lit_count` et
       `burn_wood` ; `is_lit(building)` sans état ; `first_lit_cell(state)`
       remplace `VillagerPlan.campfire_cell` ;
     - `Heating.free_hands(state)` = population − postes reliés, lu par
       `Heating.carrier_count` et `FireSupply` ;
     - `FireSupply` : constantes `PHASE_TO_FIRE`, `PHASE_TO_CENTER` ;
     - `WorkerView` : supprime `_colony_center_cell`, lit
       `ConstructionTravel.colony_center_cell` (repli `Vector2i.ZERO` pour
       les trajets de rendu) ;
     - `SiteMaterials.can_take` supprimé (mort) ;
     - `GameAudit` : réserve d'un feu dans `[0, 24]` ; trajet du feu vers un
       feu existant, charge dans `[0, 6]`, ticks positifs.
- **Fichiers** :
  - `godot/domain/building/campfire.gd` : `RESERVE_CAPACITY = 24`,
    `lit_fires`, `lit_count`, `burn_wood`, `is_lit(building)`,
    `first_lit_cell`.
  - `godot/domain/labor/work_stock.gd` : `_material_room` lu par `harvest`.
  - `godot/domain/building/heating.gd` : `free_hands`.
  - `godot/domain/building/fire_supply.gd` : phases constantes,
    `Heating.free_hands`.
  - `godot/domain/building/site_materials.gd` : retrait de `can_take`.
  - `godot/render/villager_plan.gd` : lit `Campfire.first_lit_cell`.
  - `godot/render/worker_view.gd` : centre partagé.
  - `godot/application/governor/game_audit.gd` : contrôles du feu et des
    trajets du feu.
  - `godot/ui/info_copy.gd`, `godot/ui/info_panel.gd`,
    `godot/application/queries/colony_inventory.gd` : appels
    `Campfire.is_lit(building)`.
  - `godot/tests/stock_room_test.gd` (neuf), `fire_upkeep_test.gd`,
    `campfire_test.gd`, `governor_test.gd`, `game_audit_test.gd`,
    `worker_view_test.gd`, `inventory_test.gd`, `selection_tokens_test.gd`,
    `run.gd`.
  - `docs/design/age1-villager-actions.md`, `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. `stock_room_test.gd` : stock plein → gisement et charge intacts ; place
     partielle → prélèvement partiel ; place libérée → reprise. Cycle réel
     (camp de bûcherons, carrière) avec stock au plafond sur 10 ticks sans
     débit, puis reprise quand le stock baisse, sans jamais dépasser le
     plafond.
  2. `fire_upkeep_test.gd` : sur 400 ticks avec le gouverneur, aucun tick
     d'automne avec un feu opérationnel à réserve vide ; feu allumé ≥ 370
     ticks ; réserve plafonnée à `Campfire.RESERVE_CAPACITY`.
  3. `game_audit_test.gd` : réserve de feu hors bornes, trajet de feu sans
     feu, charge négative ou trop haute, ticks non positifs.
  4. `governor_test.gd` : au tick 400, au moins un camp de bûcherons
     opérationnel (assertion d'origine de Step237 restaurée, le renouvellement
     forcé n'est plus nécessaire).
- **Commande de vérification** : `godot --headless --path godot --import` ;
  `timeout 240 godot --headless --path godot --script res://tests/run.gd` ;
  `pnpm run oracle:godot` ; `npx eslint tools/godot` ; sonde 400 / 900 / 1800
  / 3600 ticks (avant / après) ; structure (≤ 300 lignes/fichier, ≤ 60
  lignes/fonction) ; 4 mutations.
- **Porte de sortie** : tests verts (base 227 + neufs), `--import` 0, 21
  oracles sans diff, eslint 0, structure verte, 4 mutations attrapées puis
  restaurées, sondes avant / après au dossier, fiche et `STATE.md` à jour,
  commit unique non poussé. Aucun changement d'affichage : pas de capture.
- **Limites dites** :
  - la règle sans gaspillage ne vise que le bois et la pierre (gisements
    finis) et le mode économique ; les oracles TS gardent les lois directes ;
  - le bûcheron ou le carrier reste au gisement, sac vide, tant que le stock
    est plein ; le panneau ne le dit pas ;
  - l'âge 1 garde une forêt finie (pas de parc avant l'âge 2, règle TS) :
    l'effondrement est repoussé (mesure attendue ~2470 ticks au lieu de
    ~2120), pas supprimé ;
  - 24 bûches couvrent une saison d'automne (20 ticks) ; deux automnes sans
    porteur videraient la réserve ;
  - un seul porteur pour tous les feux, pas de route pour lui (inchangé).
- **Questions ouvertes** : aucune bloquante.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 2, propreté 1, cohérence 2, logique 2,
  structure 2). Critiques : (1) garder `is_lit(state, building)` avec un état
  inutilisé et trois parcours recopiés laisse une dette au lieu de la
  supprimer ; (2) une place partielle au stock doit donner un prélèvement
  partiel, sinon le dernier tick gaspille encore un reste ; (3) l'audit doit
  couvrir les nouveaux invariants (réserve 0..24, trajets du feu) pour ne pas
  laisser le contrôle incomplet ; (4) le test du gouverneur ajouté en Step237
  (attente de 15 ticks) masque la vraie assertion : la restaurer et prouver
  par la sonde que les camps restent actifs à 400 ticks ; (5) nommer la limite
  de la forêt finie et chiffrer l'amélioration avant / après.
- Corrections : plan écrit avec `lit_fires`/`first_lit_cell`/`is_lit(building)`,
  prélèvement borné par la place (partiel inclus), contrôles d'audit, test du
  gouverneur restauré, mesures avant / après dans la porte de sortie.
  Relecture : **10/10**.

## Temps 2 — Vérification du plan

- **État git** : HEAD `707e60c` sur `features/godot-campfire-upkeep`, arbre
  propre hors `docs/BILAN-GODOT-2026-12-17.md` (non suivi). Branche neuve
  `features/godot-age1-quality` créée depuis `707e60c`.
- **Tests de départ** : `timeout 240 godot --headless --path godot --script
  res://tests/run.gd` → **227 passés, 0 échec**, code 0.
- **Mesures de départ** (sonde 3600 ticks, `/tmp/base`) : bois épuisé au tick
  1515, population sous 8 au tick 2116, feu sec 1971 ticks dont 578 en
  automne ; à 400 ticks : pop 8, bois 11, feu allumé 356 ticks, sec 34 ticks
  (10 par automne), satisfaction 100, audit sain.
- **Prototype mesuré** (copie jetable `/tmp/proto`, réserve 24 + prélèvement
  borné) : 227 tests verts ; à 400 ticks : pop 8, bois 207, pierre 300, feu
  allumé 381 ticks, sec 9 ticks (démarrage uniquement, aucun en automne) ;
  bois épuisé au tick 1955, population sous 8 au tick 2472 ; à 1800 ticks :
  pop 8, bois 75, gisement de bois restant 400, 2 camps actifs.
- **Vérification** : le plan tient. `WorkStock.harvest` n'est appelé qu'en
  mode économique (`work_cycles_take_stock` vrai) : aucun oracle touché.
  `Heating.carrier_count` garde son résultat (`free_hands` rend le même
  compte). `Campfire.is_lit` est appelé par 4 modules + tests : signature
  courte, un seul parcours trié partagé.
- **Verdict** : OK.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précisions : `lit_fires` garde l'ordre des
  identifiants et le plafond `MAX_LIT_FIRES` ; `burn_wood` boucle sur
  `lit_fires` et décrémente chaque réserve ; `first_lit_cell` lit le premier
  de `lit_fires` ; `WorkStock._material_room` ne vise que `wood` et `stone` ;
  `GameAudit` valide `fire_trips` dans une fonction dédiée appelée par
  `check`.

## Temps 4 — Vérification du plan corrigé

- Relecture : plan cohérent avec `707e60c`, 227 tests verts, prototype mesuré
  sur 3600 ticks. Fonctions courtes, couches inchangées (`WorkStock` en
  `domain/labor`, `GameAudit` en `application/governor`). Aucune règle TS ni
  oracle touché.
- **Verdict** : OK, passage à l'exécution.

## Temps 5 — Exécution

1. `Campfire` : `RESERVE_CAPACITY = 24`, `lit_fires`, `lit_count`,
   `burn_wood`, `is_lit(building)`, `first_lit_cell` ; appelants alignés
   (`ColonyInventory`, `InfoCopy`, `InfoPanel`, `VillagerPlan`).
2. `WorkStock.harvest` borné par `_material_room(state, kind)` pour le bois
   et la pierre.
3. `Heating.free_hands(state)` lu par `Heating.carrier_count` et par
   `FireSupply._free_hands` ; phases `PHASE_TO_FIRE` / `PHASE_TO_CENTER`.
4. `WorkerView` : `_colony_center_cell` supprimé, centre lu via
   `ConstructionTravel.colony_center_cell` (repli `Vector2i.ZERO`).
5. `SiteMaterials.can_take` supprimé.
6. `GameAudit` : réserve du feu dans `[0, 24]` ; `_check_fire_trips` (feu
   existant, charge dans `[0, 6]`, ticks positifs).
7. Tests : `stock_room_test.gd` (2, inscrit dans `run.gd`),
   `game_audit_test.gd` (+1), `fire_upkeep_test.gd` (aucun tick sec en
   automne, feu allumé ≥ 370 ticks), `campfire_test.gd`,
   `governor_test.gd` (assertion « au moins un camp » restaurée).
8. Documentation : `docs/design/age1-villager-actions.md`, `docs/STATE.md`,
   cette fiche.

## Temps 6 — Résultat

- **Tests** : `timeout 240 godot --headless --path godot --script
  res://tests/run.gd` → **230 passés, 0 échec** (227 avant + 3 neufs), code 0,
  0 `SCRIPT ERROR`.
- **Import** : `godot --headless --path godot --import` → 0 erreur.
- **Oracles** : `pnpm run oracle:godot` → 21 fichiers sans diff.
- **Lint** : `npx eslint tools/godot` → 0.
- **Structure** : verte (`campfire` 72 l., `fire_supply` 135, `work_stock`
  146, `worker_view` 295, `heating` 211, `game_audit` 168, `site_materials`
  84, `villager_plan` 50, `stock_room_test` 97, `fire_upkeep_test` 158 ;
  fonctions ≤ 60).
- **Mutations** (attrapées puis restaurées) : réserve 12 (229 / 1 échec) ;
  borne de place retirée (228 / 2) ; audit sans trajets du feu (229 / 1) ;
  mains libres ignorant les postes (228 / 2).
- **Sondes** (ouverture réelle + gouverneur, avant → après) :
  - 400 ticks : pop 8, bois 11 → 207, pierre 300, satisfaction 100, feu
    allumé 356 → 381 ticks, feu sec 34 → 9 ticks (démarrage uniquement),
    automne sec 10 → 0 tick, audit sain, tous les bâtiments dont 2 camps
    actifs (avant : renouvellement au tick 395) ;
  - 900 ticks : pop 8, bois 299 → 259, pierre 300, feu allumé 881 ticks (sec
    9 de démarrage), bois restant au gisement 1600 ;
  - 1800 ticks : pop 8, bois 0 → 75, pierre 300, 2 camps actifs, bois restant
    400 (avant : gisements épuisés, plus de camp), feu allumé 1781 ticks ;
  - 3600 ticks : bois épuisé au tick 1955 (avant 1515), population sous 8 au
    tick 2472 (avant 2116), 3 habitants à la fin (limite âge 1 inchangée :
    forêt finie, pas de parc avant l'âge 2).
- **Aucun changement d'affichage** : pas de capture (aucun texte, panneau ni
  décor modifié).
- **Résultat (boucle du vault)** : **10/10** (élégance 2, propreté 2,
  cohérence 2, logique 2, structure 2) — preuves : 230 tests, 21 oracles sans
  diff, structure verte, 4 mutations, sondes avant / après 400 à 3600 ticks.
- **Limites dites** : règle sans gaspillage limitée au bois et à la pierre en
  mode économique ; cycle en attente au gisement, sac vide, non signalé dans
  le panneau ; forêt d'âge 1 finie (effondrement repoussé, pas supprimé) ;
  24 bûches = un automne ; un seul porteur pour tous les feux, sans route.
- **Commit** : `features/godot-age1-quality`, un commit, non poussé.

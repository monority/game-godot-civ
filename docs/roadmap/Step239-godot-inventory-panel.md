# Step239 — Godot : panneau Inventaire (habitants, maisons, bâtiments), âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : « améliorer l'interface pour voir l'inventaire des
habitants par exemple ? et des maisons et autres batiments ? Coder
intelligemment structuré logique en fonctions modulaires. 10/10 avec pipeline
quality ». Branche `features/godot-inventory-panel` (empilée sur
`features/godot-site-materials`, `9a36102`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : l'interface ne montre que les six compteurs globaux
  (`ResourceBar`), l'état de la colonie et du bâtiment sélectionné
  (`InfoPanel`). Impossible de voir ce que porte chaque habitant actif, ni le
  contenu d'une maison ou d'un autre bâtiment sans cliquer chacun d'eux.
  Les données existent déjà : `state.worker_cycles` (charge et phase de
  chaque poste), `state.shipments` (colis en route), `Heating` (coffre et
  porteurs), `Manoeuvres` (chantiers tenus), `Campfire`, `Healer`,
  `Residence`, `Storage` (plafonds).
- **Objectif** : un panneau « Inventaire » lisible, en haut à droite sous le
  panneau d'information, ouvert par la touche `I` ou le bouton
  `Inventaire (I)` de la barre du haut, fermé par la même bascule.
  Trois sections :
  1. **Stock** : nourriture, eau, bois, pierre avec leur plafond
     (`Storage`), herbes rares ;
  2. **Habitants** : résumé (population, lits, postes tenus, manœuvres,
     porteurs de chauffage) puis une ligne par habitant actif : métier,
     phase, charge en sac (`WorkCycles`), colis en route (`shipments`),
     porteurs de chauffage (`Heating`) et manœuvres de chantier
     (`Manoeuvres` + `SiteMaterials.load_kind`) ;
  3. **Bâtiments** : une ligne par bâtiment, ordre canonique des cases :
     maison = palier, lits, coffre de bois (`Building.wood` / plafond
     `Heating.house_chest_capacity`) ; feu = allumé/éteint ; guérisseur =
     soin prêt ou attente d'herbes ; chantier = ligne d'`InfoCopy` ;
     autres = état ou raison d'`Activity`.
- **Architecture** (fonctions modulaires, aucune règle dans l'UI) :
  - `godot/application/queries/colony_inventory.gd` (neuf, `ColonyInventory`),
    lecture seule : `stock(state)`, `summary(state)`, `villagers(state)`,
    `buildings(state)` ; renvoie des dictionnaires bruts, sans texte.
  - `godot/ui/inventory_copy.gd` (neuf, `InventoryCopy`) : mise en texte
    française des lignes (`stock_line`, `summary_line`, `villager_line`,
    `building_line`, libellés de métier, phase et matière).
  - `godot/ui/inventory_panel.gd` (neuf, `InventoryPanel`) : panneau
    défilant (`ScrollContainer`), `setup()`, `set_state(state)`, lignes
    exposées pour les tests.
  - `godot/ui/toolbar.gd` : bouton `Inventaire (I)`, panneau sous
    `InfoPanel`, `toggle_inventory()`, touche `I` par
    `_unhandled_key_input` et `is_inventory_key` (pure, testable) ; mémorise
    le dernier état reçu par `set_resources` pour mettre à jour le panneau
    à l'ouverture.
  - `godot/main.gd` reste à 300 lignes : aucune ligne ajoutée.
  - Aucune règle TS ni oracle touché.
- **Fichiers** :
  - `godot/application/queries/colony_inventory.gd` (+ `.uid`),
  - `godot/ui/inventory_copy.gd` (+ `.uid`),
  - `godot/ui/inventory_panel.gd` (+ `.uid`),
  - `godot/ui/toolbar.gd`,
  - `godot/tests/inventory_test.gd` (+ `.uid`), `godot/tests/run.gd`,
  - `docs/design/age1-villager-actions.md` (renvoi vers le panneau),
    `docs/STATE.md`, cette fiche.
- **Tests prévus** :
  1. `ColonyInventory.stock` et `summary` : valeurs, plafonds de `Storage`,
     lits, postes tenus, manœuvres, chauffage ; textes de `InventoryCopy` ;
  2. `villagers` : cycles de travail (bois, cueillette avec herbes, eau au
     retour), manœuvre qui porte ou attend, porteur de chauffage, colis en
     route ; une ligne par rôle, charge lisible ;
  3. `buildings` : ordre canonique, maison (palier, lits, coffre), feu
     allumé puis éteint, guérisseur prêt puis sans herbe, chantier en
     construction, dépôt et Centre ;
  4. panneau : `InventoryPanel.set_state` remplit stock, résumé, lignes
     habitants et bâtiments ; `Toolbar.toggle_inventory` ouvre et ferme,
     met à jour depuis le dernier état, bouton et touche `I` reconnue ;
     scène réelle : après `toggle_inventory` + `_refresh_info`, le panneau
     est visible avec le Centre et les habitants de l'ouverture.
- **Commandes de vérification** : `godot --headless --path godot --import` ;
  `timeout 240 godot --headless --path godot --script res://tests/run.gd` ;
  `pnpm run oracle:godot` ; `npx eslint tools/godot` ; capture 1280 × 800
  avec le panneau ouvert (`~/.agent-box/game-build.sh shots --project godot
  --name nova --size 1280x800`).
- **Porte de sortie** : `--import` 0 ; `tests/run.gd` vert (base 206) ;
  21 oracles sans diff ; `npx eslint tools/godot` 0 ; structure verte
  (≤ 300 lignes/fichier, ≤ 60 lignes/fonction) ; 4 mutations attrapées puis
  restaurées ; capture 1280 × 800 regardée panneau ouvert ; fiche et
  `STATE.md` à jour ; commit unique sur `features/godot-inventory-panel`,
  non poussé.
- **Limites dites** :
  - l'inventaire est une lecture : aucun clic sur une ligne pour sélectionner
    le bâtiment (la sélection reste sur la carte) ;
  - les habitants restent un modèle agrégé (pas d'identité individuelle) :
    une ligne par porteur actif ou par rôle, pas huit fiches nominatives ;
  - le panneau affiche le bois, la pierre, la nourriture et l'eau ; les
    planches et les outils restent cachés (toujours nuls à l'âge 1) ;
  - la touche `I` ne s'ouvre pas pendant une saisie de texte (aucune saisie
    à l'âge 1).

## Temps 2 — Vérification du plan

- **État git** : HEAD `9a36102` sur `features/godot-site-materials` ; branche
  neuve `features/godot-inventory-panel` créée depuis `9a36102`. Arbre : seuls
  non suivis `docs/BILAN-GODOT-2026-12-17.md` et
  `docs/roadmap/Step237-godot-campfire-upkeep.md` (ne pas committer).
- **Tests de départ** (`timeout 240 godot --headless --path godot --script
  res://tests/run.gd`) : **206 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
- **Sources lues** : `docs/godot/PIPELINE.md`, `docs/roadmap/Step195-architecture-godot.md`,
  `docs/roadmap/Step238-godot-site-materials.md`, `godot/ui/toolbar.gd`,
  `info_panel.gd`, `info_copy.gd`, `resource_bar.gd`, `time_bar.gd`,
  `action_copy.gd`, `godot/main.gd` (300 lignes), `application/inspector.gd`,
  `domain/simulation/game_state.gd`, `building/building.gd`,
  `residence.gd`, `heating.gd`, `campfire.gd`, `healer.gd`,
  `site_materials.gd`, `construction_travel.gd`, `activity.gd`,
  `labor/work_cycles.gd`, `work_stock.gd`, `jobs/jobs.gd`, `jobs_access.gd`,
  `manoeuvres.gd`, `network/network.gd`, `population/population.gd`,
  `storage/storage.gd`, `resource/resource_stock.gd`,
  `production/goods_shipment.gd`, `content/age_one_content.gd`,
  `content/building_catalog.gd`, `render/villager_plan.gd`,
  `render/worker_view.gd`, `render/work_cycle_view.gd`,
  `tests/structure_test.gd`, `tests/info_panel_test.gd`,
  `tests/toolbar_test.gd`, `tests/scene_test.gd`,
  `tests/site_materials_test.gd`, `tests/run.gd`.
- **Vérification** :
  - `main.gd` fait 300 lignes : la garde de structure refuse toute ligne en
    plus. Le plan évite `main.gd` : `Toolbar` porte le bouton, le panneau et
    la touche `I` (`_unhandled_key_input`, appelé avant `_unhandled_input`
    de `main.gd`), et met à jour le panneau depuis `set_resources(state)`
    appelé à chaque tick par `_refresh_info()`.
  - La garde des couches autorise `ui` à citer `domain`, `render` et `ui`
    (`InventoryCopy` cite `InfoCopy`, `InventoryPanel` cite
    `ColonyInventory`) ; `application` peut citer `domain` ;
    `ColonyInventory` n'appelle ni `ui` ni `render`.
  - Les plafonds `Storage.food_capacity`, `water_capacity`,
    `material_capacity` et `Heating.house_chest_capacity` existent et sont
    publics ; `Jobs.staffing_decision(state)` peut être partagée entre les
    lectures d'`Activity` d'un même état.
  - `WorkCycles.active_cycles` trie les identifiants et rend les cycles
    actifs ; `Manoeuvres.manned_site_ids` donne les chantiers tenus ;
    `Heating.carrier_count` les porteurs de chauffage ; `state.shipments`
    les colis en route.
- **Verdict** : OK.

## Temps 3 — Plan de correction

- Aucun écart avant exécution. Écarts relevés à l'exécution :
  1. `test_villager_lines_show_loads_and_roles` faisait 61 lignes (garde
     ≤ 60) : factorisation par un helper `_cycle(...)` ;
  2. le test de scène supposait 8 habitants dès le départ alors que le kit
     de départ en donne 5 (la population grandit avec les maisons) : le
     test compare maintenant le résumé à `scene.state.population` ;
  3. la capture montrait la dernière ligne de bâtiment coupée : hauteur du
     panneau portée de 420 à 450 px, recapturé et vérifié.

## Temps 4 — Vérification du plan corrigé

- Le plan corrigé ne change aucune règle : seuls la longueur du test et la
  hauteur du panneau bougent. Tests de départ **206 passés, 0 échec**.

## Temps 5 — Exécution

- Pas 1 `godot/application/queries/colony_inventory.gd` (neuf, 142 lignes) :
  `stock`, `summary`, `villagers`, `buildings` et helpers privés.
- Pas 2 `godot/ui/inventory_copy.gd` (neuf, 193 lignes) : stock, résumé,
  lignes d'habitants et de bâtiments, libellés de métier, phase et matière.
- Pas 3 `godot/ui/inventory_panel.gd` (neuf, 109 lignes) : panneau défilant
  (380 × 450), titre, stock, sections habitants et bâtiments.
- Pas 4 `godot/ui/toolbar.gd` (220 lignes) : bouton `Inventaire (I)` dans la
  barre du haut, panneau sous `InfoPanel`, `toggle_inventory`,
  `is_inventory_key`, `_unhandled_key_input`, mise à jour depuis
  `set_resources` ; `main.gd` inchangé (300 lignes).
- Pas 5 `godot/tests/inventory_test.gd` (6 tests, 287 lignes) + `run.gd`.
- Pas 6 doc : `docs/design/age1-villager-actions.md` (sous-section
  panneau Inventaire), `docs/STATE.md`, cette fiche.
- **Vérifications** :
  - `godot --headless --path godot --import` : code 0, 0 `SCRIPT ERROR`.
  - `tests/run.gd` : **212 passés, 0 échec**, code 0, 0 `SCRIPT ERROR`.
  - `pnpm run oracle:godot` : 21 oracles, aucun diff (`fixtures` propre).
  - `npx eslint tools/godot` : code 0.
  - Structure (test vert) : `colony_inventory` 142, `inventory_copy` 193,
    `inventory_panel` 109, `toolbar` 220, `inventory_test` 287, `main` 300,
    `info_copy` 117, `info_panel` 80 ; fonctions ≤ 60.
  - 4 mutations attrapées puis restaurées (chaque fois 211 passés,
    1 test en échec) :
    1. herbes de cueillette ignorées dans la charge →
       `test_villager_lines_show_loads_and_roles` en échec ;
    2. coffre de maison forcé à zéro →
       `test_building_lines_show_contents_and_status` en échec (2 assertions) ;
    3. panneau non rempli à l'ouverture par le bouton →
       `test_inventory_panel_fills_and_toggles` en échec (2 assertions) ;
    4. répétition de touche acceptée pour `I` →
       `test_inventory_panel_fills_and_toggles` en échec.
  - Capture 1280 × 800 regardée (`~/scratch/builds/nova/shots/shot-0002.png`,
    gouverneur actif à 4×, panneau ouvert, `main.gd` restauré après) :
    tick 38, 8 habitants, satisfaction 100/100, stock nourriture 173/600,
    eau 152/600, bois 61/300, pierre 52/300, herbes 112 ; résumé « 8
    habitants · 8 lits · postes tenus : 7 » ; 6 habitants actifs listés
    avec leur sac (cueilleurs, porteur d'eau, carrier, bûcherons) ;
    bâtiments alignés (2 camps, 2 maisons avec coffre 0/32, hutte, feu
    allumé, guérisseur, dépôt) ; panneau défilant sur 450 px, sans
    chevauchement avec la barre d'outils ; bouton `Inventaire (I)` lisible
    en haut à droite.

## Temps 6 — Résultat

- Le panneau Inventaire est livré : touche `I` ou bouton `Inventaire (I)`,
  stock avec plafonds, habitants actifs avec charges, et contenu de chaque
  bâtiment ; lecture seule, aucune règle dans l'interface, `main.gd` intact.
- Liste d'amélioration : vide pour ce lot ; limites dites (lecture seule
  sans clic de sélection, habitants agrégés sans fiche nominative,
  planches et outils cachés, pas de saisie de texte à l'âge 1) reportées
  dans `docs/STATE.md`.
- Commit unique sur `features/godot-inventory-panel`, non poussé.

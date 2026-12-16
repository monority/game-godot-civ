# Step219 — Godot : chantier visible et habitants qui circulent (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « amélioration
jusqu'à temps qu'on atteint un niveau pro / habitants qui se déplacent /
construction qui est visible etc. ». Branche `features/godot-visible-village`
(empilée sur `features/godot-goods-carriers`, `e6201bf`), un commit, non
poussé.

## Temps 1 — Plan

- **But** : un chantier se voit grandir (dalle, échafaudage, matériaux, murs
  qui montent, toit à la fin) et les habitants qui ne travaillent pas se
  déplacent dans le village au lieu de rester invisibles.
- **Règle neuve (Godot d'abord, décor seulement)** :
  - `SiteProgress` (`godot/domain/building/site_progress.gd`) : lecture pure
    de l'avancement d'un chantier. `is_site(building)` (statut
    `underConstruction`), `work_fraction(building)` de 0 (pose) à 1
    (opérationnel) : `1 - construction_ticks_left / (construction_ticks + 1)`
    (`construction_ticks = 2` à l'âge 1, le `+ 1` est le tick de portage),
    `materials_arrived(building)` (`travel_ticks_left <= 0` ou plus chantier).
    Aucune règle de jeu ne lit ce module, aucun oracle changé.
  - `BuildingView` : un bâtiment opérationnel est rendu complet comme avant
    (`<Type>WorkWalls`, `<Type>WorkRoofs`). Pour chaque chantier :
    - `SiteFoundations` : dalle grise 0,86 × 0,05 × 0,86 au sol ;
    - `SiteScaffolds` + `SiteScaffoldBars` : 4 poteaux bois et 4 barres
      hautes autour de la case, hauteur = hauteur des murs + 0,34 ;
    - `SiteMaterials` : 2 planches empilées au coin sud-est de la case ;
    - `<Type>SiteWalls` : murs du type, teintés vers le gris de chantier,
      hauteur = hauteur du type × `work_fraction` (aucun mur à 0, murs
      pleins à 1) ;
    - aucun toit pendant le chantier : le toit arrive avec l'opérationnel.
  - `PersonMesh` (`godot/render/person_mesh.gd`) : fabrique commune des
    jetons humains — ouvrier (casque jaune + marteau), porteur (sac coloré par
    marchandise), habitant (tunique, ni casque ni sac).
  - `WorkerView` : habitants visibles (`villager_tokens`), nombre =
    `population - (chantiers tenus + postes dotés)`, plafonné à 4
    (`MAX_VILLAGERS`). Chacun marche en aller-retour entre une maison
    opérationnelle (la plus ancienne d'abord, rotation) et le Centre ; sans
    maison, il tourne autour du Centre (rayon 0,9 à 1,05). Vitesse 0,8
    case/s.
  - `WorldSignature.of` : ajoute `t:travel:construction` pour un chantier,
    pour que la vue du monde se reconstruise quand les murs montent.
- **Fichiers** : `godot/domain/building/site_progress.gd`,
  `godot/render/person_mesh.gd` (neufs + `.uid`),
  `godot/render/building_view.gd`, `godot/render/worker_view.gd`,
  `godot/application/world_signature.gd`, tests `godot/tests/building_test.gd`
  (+1), `info_panel_test.gd` (+1 assertion), `render_test.gd` (1 test neuf et
  le test des 8 types mis à jour vers le décor de chantier),
  `worker_view_test.gd` (+2).
- **Oracles** : aucune règle portée n'a changé ; `pnpm run oracle:godot` doit
  rester à 21 fichiers sans diff.
- **Porte de sortie** : 125 tests Godot verts, oracles sans diff, 6 mutations
  attrapées, capture 1280×800 regardée, structure verte, aucun âge 2 ou 3,
  commit non poussé.
- **Limites dites** : décor seulement, aucune règle de jeu changée ; un seul
  chantier ne montre pas de grue ni de matériaux qui se déplacent ; quatre
  habitants visibles au plus ; les habitants marchent en ligne droite (pas de
  chemin par les routes) ; aucune animation de bras ou de pause.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas modifier les snapshots
  d'oracle ni les champs de règle ; (2) garder les noms de nœuds testables et
  une fonction pure pour la hauteur des murs ; (3) une seule fabrique de
  jetons humains pour éviter la copie ; (4) la vue du monde doit suivre
  l'avancement du chantier, pas seulement le statut ; (5) montrer les
  habitants même sans maison (ouverture réelle : 5 colons, aucune maison).
- Corrections avant exécution : `SiteProgress` séparé, `PersonMesh` partagé,
  `WorldSignature` avec les ticks de chantier, tour autour du Centre sans
  maison, `BuildingView.site_wall_transform` pure. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-visible-village` depuis
  `features/godot-goods-carriers` (`e6201bf`), dépôt propre.
- Tests de départ : `tests/run.gd` → **121 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `building_view.gd` (128 lignes), `worker_view.gd` (260),
  `world_signature.gd` (19), `main.gd` (298), `commands.gd`, `building.gd`,
  `jobs_access.gd`, `manoeuvres.gd`, `render_test.gd`, `worker_view_test.gd`,
  `info_panel_test.gd`.
- Écarts trouvés :
  - `worker_view.gd` à 260 lignes et `main.gd` à 298 : la fabrique de jetons
    est sortie dans `PersonMesh` pour laisser `WorkerView` sous 300 lignes
    sans toucher `main.gd` ;
  - les tests existants attendaient `ResidenceSiteRoofs` et
    `WellSiteWalls` pour un chantier : remplacés par les assertions du décor
    de chantier (dalle, échafaudage, matériaux, murs croissants), plus fortes ;
  - `MultiMesh.get_instance_transform` ne rend que l'identité en mode sans
    écran (rendu factice) : la hauteur des murs est testée via la fonction
    pure `BuildingView.site_wall_transform`, pas via le MultiMesh.

## Temps 3 — Plan de correction

- `PersonMesh.make(parent, kind)` remplace `WorkerView._make_person`.
- `BuildingView` : `_clear()` en tête de `build`, `site_wall_transform` pure,
  tableaux `Array[Transform3D]` typés pour `Primitive.add_group`.
- `WorkerView._villager_places(sites)` reçoit la liste des chantiers tenus
  déjà calculée (pas `_sites`, encore ancienne au premier `sync`).

## Temps 4 — Vérification du plan corrigé

- `--import` code 0, `--check-only` propre sur `main.gd` (état de
  démonstration temporaire).

## Temps 5 — Exécution

- Pas 1 : `SiteProgress` (28 lignes) + test `building_test.gd`.
- Pas 2 : `PersonMesh` (63 lignes), `WorkerView` (291 lignes) : habitants.
- Pas 3 : `BuildingView` (241 lignes) : dalle, échafaudage, matériaux, murs
  qui montent, toit à la fin.
- Pas 4 : `WorldSignature` : ticks de chantier dans la signature + assertion
  dans `info_panel_test.gd`.
- Pas 5 : tests `render_test.gd` (1 neuf + mise à jour), `worker_view_test.gd`
  (+2).
- Vérifié : `--import` code 0 ; `tests/run.gd` → **125 passés, 0 échec**,
  code 0 ; `pnpm run oracle:godot` → 21 oracles, aucun diff ; `npx eslint
  tools/godot` → 0 ; structure verte.

## Temps 6 — Plan de correction / amélioration

- 7 mutations comportementales attrapées puis restaurées (code 1 à chaque) :
  - M1 : `SiteProgress.work_fraction` rend toujours 1 → 3 échecs ;
  - M2 : `BuildingView` ne rend aucun mur de chantier → 1 échec ;
  - M3 : échafaudage sans barres → 1 échec ;
  - M4 : `WorldSignature` sans les ticks de chantier → 1 échec ;
  - M5 : `WorkerView` ne crée aucun habitant → 2 échecs ;
  - M6 : poste doté non déduit du nombre d'habitants → 1 échec ;
  - M7 : habitant avec casque → 1 échec.
- Capture 1280×800 regardée avec un état de démonstration temporaire non
  commité (4 bâtiments posés autour du Centre, horloge 4×, captures à 0,2 s
  puis 0,6 s) :
  - image 1 : deux maisons et un puits en chantier avec cadre d'échafaudage,
    murs bas grisés et planches au coin ; ouvriers casque jaune près du
    Centre, habitant en tunique au sud ;
  - image 2 : les murs montent dans les cadres (murs au tiers puis aux deux
    tiers), ouvriers visibles, un début de carrière en haut ;
  - image 4 : chantiers terminés (toits rouges, hutte verte, puits), un
    porteur sac bleu près de la hutte et un habitant en tunique au sud du
    Centre.
- Limites : voir § Temps 1 ; suite possible : ordre de construction lisible
  (file d'attente, priorité), puis sauvegarde.

## Vérifié

- Tests Godot : **125 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 7 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0 ; structure verte.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — chantier lisible de la pose au toit, habitants qui
  circulent, fabrique de jetons partagée, aucune règle ni oracle changé,
  7 mutations attrapées, limites dites.

# Step216 — Godot : ouvriers et porteurs visibles (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « il faut améliorer
les fondations et les mécaniques. Il faut que : on puisse avoir un âge 1
jouable et parfait. Les mécaniques comme : la construction - les transporteurs
qui se déplacent. On code d'abord les mécaniques ensuite on passera aux âges
suivants. » Branche `features/godot-workers-view` (empilée sur
`features/godot-pacing`, `4abcacb`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : à l'ouverture Godot, aucun mécanisme n'est visible en train de
  travailler. Le tick âge 1 dit qu'un chantier n'avance que sous un manœuvre
  (`Manoeuvres.manned_site_ids`) et que des porteurs livrent le bois de
  chauffage en automne (`Heating.carrier_count`, `Heating.deliver_wood`), mais
  l'écran ne montre ni ouvrier ni porteur. Un bâtiment en chantier est seulement
  teinté. C'est le « chantier visible » de la tranche verticale TS (Step191bis)
  qui n'avait pas encore été porté au rendu Godot.
- **But du lot** : rendre la construction et le portage du bois lisibles à
  l'écran, sans changer la loi. Un ouvrier (casque jaune, corps cyan, marteau
  animé) se tient au bord de chaque chantier tenu par un manœuvre ; un porteur
  (sac de bois sur le dos) marche entre le Centre et chaque maison à garnir
  pendant l'automne. Les emplacements sont dérivés de la loi, pas inventés.
- **Godot** :
  - `godot/render/worker_view.gd` (`WorkerView`) : jetons primitifs, liste
    relue à chaque image (`sync` ne reconstruit que si la signature change),
    animation continue (`advance(delta)`), position des ouvriers au bord de la
    case du chantier, marteau oscillant, porteurs en aller-retour sur le
    segment Centre → maison à `WALK_SPEED = 1,4` case/s (rendu seulement).
  - `godot/domain/building/heating.gd` : `Heating.delivery_targets(state)`
    extrait de `deliver_wood` (mêmes cibles, même tri : coffre le plus vide
    d'abord, puis identifiant) pour que le rendu lise la même liste que la loi
    au lieu de la recopier.
  - `godot/main.tscn` + `godot/main.gd` (298 lignes) : nœud `WorkerView` et
    `worker_view.bind(state)`.
- **Oracles** : aucune règle changée ; `pnpm run oracle:godot` reste à 21
  fichiers, aucun diff.
- **Tests Godot** (`godot/tests/worker_view_test.gd`, 3 tests) : un ouvrier sur
  le seul chantier tenu, marteau qui bouge, déplacement quand le chantier
  change, deux ouvriers pour deux mains libres, aucun sans chantier ; porteur
  visible en automne seulement, qui marche entre le Centre et la maison, aucun
  au printemps ni coffres pleins ; scène principale liée et ouvrier présent
  après une pose.
- **Porte de sortie** : tests Godot verts (110), capture 1280×800 regardée,
  mutations attrapées, `--import` sans erreur, commit non poussé.
- **Limites dites** : lot de rendu, la loi ne bouge pas (pas encore de temps
  de trajet, ni de portage d'eau ou de nourriture) ; un porteur visible par
  porteur compté, sans file ni trajet par route ; les ouvriers restent posés au
  bord du chantier, ils ne viennent pas du Centre.
- **Suite des mécaniques âge 1** (à décider avec le propriétaire) : trajet réel
  des matériaux vers le chantier (temps lié à la distance, la loi change et les
  dates sont remesurées) ; porteurs d'eau et de nourriture visibles ; ordre de
  construction lisible.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) ne pas recopier la liste des
  maisons cibles dans le rendu, l'extraire de `Heating` pour une seule source ;
  (2) garder `main.gd` sous 300 lignes et une fonction sous 60 lignes ;
  (3) distinguer clairement rendu et loi dans la fiche, ne pas laisser croire
  que le trajet change la simulation ; (4) capturer un état réel avec chantier
  et automne, pas seulement l'ouverture vide.
- Corrections avant exécution : `Heating.delivery_targets` public et partagé
  avec `deliver_wood`, `WorkerView` branchée par un nœud de scène, capture avec
  état de démonstration temporaire non commité. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-workers-view` depuis `features/godot-pacing`
  (`4abcacb`), dépôt propre.
- Tests de départ : `godot --headless --path godot --script res://tests/run.gd`
  → **107 passés, 0 échec**, code 0.
- Oracles de départ : `pnpm run oracle:godot` → 21 oracles écrits, aucun diff.
- Sources relues : `godot/main.gd` (295 lignes avant, 11 de marge utile),
  `godot/render/selection_view.gd`, `godot/render/primitive.gd`,
  `godot/domain/building/heating.gd`, `godot/domain/jobs/manoeuvres.gd`,
  `godot/tests/render_test.gd`, `godot/tests/scene_test.gd`,
  `godot/tests/structure_test.gd`, `src/renderer/scene/site.ts` (ouvrier du
  rendu TS : casque jaune, corps cyan, marteau articulé).
- Écart trouvé : `Heating` garde la liste des maisons cibles privée dans
  `deliver_wood` ; le rendu aurait dû la recopier. Corrigé en l'extrayant.

## Temps 3 — Plan de correction

- Extraire `Heating.delivery_targets`, `deliver_wood` l'appelle (aucun
  changement de comportement, oracle inchangé).
- `WorkerView` : `bind` affiche tout de suite (`advance(0.0)`), pas seulement
  au premier `_process` — sinon la première image de test lisait une position
  nulle.
- Jetons agrandis après la première capture (corps, tête, casque, sac, marteau)
  pour rester lisibles à la distance de caméra du jeu.

## Temps 4 — Vérification du plan de correction

- Après correction de `bind` : **110 passés, 0 échec**, code 0.
- Capture de contrôle : ouvrier casque jaune et marteau sur le chantier,
  porteur cyan entre le Centre et la maison (décalé entre deux images).

## Temps 5 — Exécution

- Fichiers : `godot/render/worker_view.gd` (186 lignes, `+ .uid`),
  `godot/tests/worker_view_test.gd` (105 lignes, `+ .uid`),
  `godot/domain/building/heating.gd` (`delivery_targets`),
  `godot/main.gd` (298 lignes), `godot/main.tscn` (`WorkerView`),
  `godot/tests/run.gd`, `godot/tests/scene_test.gd`.
- Vérifié : `godot --headless --path godot --import` code 0 ; tests Godot →
  **110 passés, 0 échec**, code 0 ; `pnpm run oracle:godot` → 21 oracles,
  aucun diff ; structure verte (fichiers et fonctions dans les bornes, couches
  respectées).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 : ouvrier sur tous les chantiers au lieu des seuls chantiers tenus →
    1 échec (attendu 1, obtenu 2) ;
  - M2 : porteurs immobiles (`t` constant) → 1 échec (« le porteur marche ») ;
  - M3 : porteurs visibles toute l'année (`delivery_targets().size()` au lieu
    de `carrier_count`) → 1 échec (« aucun porteur au printemps ») ;
  - M4 : marteau immobile → 1 échec (« le marteau bouge »).
- Capture 1280×800 (`~/scratch/builds/nova/shots/shot-0002.png`) regardée avec
  un état de démonstration temporaire non commité (un chantier, une maison
  active, tick 60 en automne, bois 20) : « Tick 61 · Automne », « Saison :
  Automne (29 ticks restants) », ouvrier casque jaune + marteau gris au bord du
  chantier, porteur cyan et sac brun en marche entre le Centre et la maison
  (position décalée entre `shot-0002` et `shot-0003`). L'ouverture réelle ne
  montre ni chantier ni porteur (aucun chantier posé, saison printemps).
- Limites : rendu seul, aucune règle changée ; pas de trajet par route, pas de
  portage d'eau ou de nourriture.

## Vérifié

- Tests Godot : **110 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Capture 1280×800 regardée (état temporaire de démonstration).
- `--import` code 0.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — rendu lisible, loi inchangée, une seule source pour
  les cibles de livraison, tests et capture à l'appui. Limites dites : lot de
  rendu, le trajet réel viendra dans le lot suivant.

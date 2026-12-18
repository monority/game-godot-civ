# Step211 — Godot : barre des ressources lisible (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement, demande du propriétaire (2026-12-16) : « améliorer l'interface
pour que je vois les ressources ». Branche `features/godot-resource-hud`
(empilée sur `features/godot-residence-heating`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : remplacer la petite ligne « Bois 30 · Pierre 0 » par une
  barre de ressources claire en haut à gauche : habitants, nourriture, eau,
  bois, pierre. Chaque compteur a un libellé lisible, une valeur en gros
  caractères et une pastille de couleur. La barre se met à jour à chaque pose.
- **Décisions de conception** :
  - **Cinq compteurs seulement** : les cinq ressources de l'âge 1
    (`population`, `food`, `water`, `wood`, `stone`). L'argent (âge 2), les
    planches et les outils (atelier, âge 2) restent cachés tant qu'ils valent
    toujours zéro à l'âge 1 : des zéros sans usage brouillent la lecture.
  - **Couleurs liées à la carte** : la pastille reprend la couleur du repère
    de la carte (nourriture rouge comme la cueillette, bois vert comme la
    forêt, pierre gris comme les rochers, eau bleu, habitants sable) pour que
    le joueur relie le chiffre et le décor.
  - **Classe séparée** : `godot/ui/resource_bar.gd` (`ResourceBar extends
    PanelContainer`) construit la barre et expose `set_values(food, water,
    wood, stone, population)` plus `value_labels` (dictionnaire clé → `Label`)
    pour les tests. `Toolbar` la place en haut à gauche et expose
    `set_resources(state)`.
  - **Types lisibles** : libellé petit (13 px, gris clair) au-dessus, valeur
    en 22 px, pastille 12 × 12 ; séparation 16 px entre compteurs ; panneau
    du thème par défaut.
- **Étapes** :
  - **E1** — `ResourceBar` ; `Toolbar` remplace `stocks_label`/`set_stocks`
    par `resource_bar`/`set_resources(state)` ; `main.gd` appelle
    `set_resources(state)` à l'ouverture et après chaque pose ou route ;
    `toolbar_test.gd` mis à jour (barre présente, cinq compteurs, valeurs
    d'un état, mise à jour). Critère : `--import` 0, tests verts.
  - **E2** — Capture 1280×800 regardée : lisibilité des cinq compteurs, pas
    de chevauchement avec le décor ni la barre du bas.
  - **E3** — Mutation (champ oublié ou mal lu dans `set_values` / un compteur
    retiré) attrapée, contrôles complets, fiche et STATE, commit.
- **Limites connues** :
  - Toujours pas de tick : les valeurs ne bougent que par les dépenses de
    pose (le bois et la pierre baissent, la population reste 5).
  - Pas de jauge de satisfaction ni de saison affichée : elles viendront avec
    le tick (Step213).
  - Aucune icône dessinée : pastilles de couleur et texte seulement.
- **Porte de sortie** : barre lisible à l'image (1280×800), cinq valeurs
  justes et testées, mutation attrapée, structure verte, aucune règle
  d'âge 2 ou 3.

### Note du plan (boucle du vault)

- Première note : **9/10** (élégance 1,5, propreté 1,5, cohérence 2, logique 2,
  structure 2). Critiques : (1) tout mettre dans `Toolbar` la ferait grossir
  et mélangerait deux rôles ; (2) les couleurs doivent être celles des repères
  de la carte, pas des teintes arbitraires ; (3) un test ne doit pas lire des
  pixels.
- Corrections avant exécution : `ResourceBar` séparée dans `ui` ;
  `value_labels` exposé pour les tests ; couleurs reprises de `MarkerView` et
  de la forêt ; capture en 1280×800. Relecture : **10/10** (élégance 2,
  propreté 2, cohérence 2, logique 2, structure 2). Exécution autorisée.

## Temps 2 — Vérification du plan

- Basculé sur `features/godot-resource-hud` depuis
  `features/godot-residence-heating` (`be9605b`), dépôt propre.
- Tests de départ : **93 passés, 0 échec**, code 0.
- Sources relues : `godot/ui/toolbar.gd`, `godot/main.gd`,
  `godot/tests/toolbar_test.gd`, `godot/domain/resource/resource_stock.gd`,
  `godot/render/marker_view.gd` (couleurs des repères : cueillette, gibier,
  pierre), `godot/render/forest_view.gd` (couleurs de la forêt).

## Temps 3 — Plan de correction

- Aucun écart : les cinq champs existent sur `GameState` / `ResourceStock`
  (`population`, `food`, `water`, `wood`, `stone`). `main.gd` appelle déjà
  `toolbar.set_stocks` aux trois bons endroits (ouverture, après changement) ;
  seul le nom de l'appel change.

## Temps 4 — Vérification du plan corrigé

- `ResourceBar` dans `ui` (cite `content`, `domain`, `render`, `ui` : ici
  seulement `ui`/contrôles Godot) ; `Toolbar` cite `ResourceBar` ; `main.gd`
  hors couches. Un `class_name` par fichier, fichiers ≤ 300 lignes, fonctions
  ≤ 60 lignes. Tests de départ toujours verts.

## Temps 5 — Exécution

- **E1** — `godot/ui/resource_bar.gd` (`ResourceBar` : cinq compteurs
  `population`, `food`, `water`, `wood`, `stone`, libellé 13 px, pastille
  12 × 12 à la couleur du repère de la carte, valeur 22 px, `setup()`
  idempotent, `set_values(food, water, wood, stone, population)`,
  `value_labels` exposé) ; `godot/ui/toolbar.gd` remplace
  `stocks_label`/`set_stocks` par `resource_bar`/`set_resources(state)` ;
  `godot/main.gd` appelle `set_resources(state)` aux deux endroits (ouverture
  et après chaque pose) ; `godot/tests/toolbar_test.gd` : ancien test de
  `stocks_label` retiré, test `test_resource_bar_shows_age_one_resources`
  ajouté (cinq compteurs présents, valeurs après `set_values`, valeurs lues
  dans un `GameState` via `toolbar.set_resources`). Vérifié : `--import` 0,
  **94 passés, 0 échec**, code 0.
- **E2** — Capture 1280×800 regardée : en haut à gauche, « Habitants 5 »
  (pastille sable), « Nourriture 0 » (rouge), « Eau 0 » (bleu), « Bois 30 »
  (vert), « Pierre 0 » (gris). Les cinq compteurs sont alignés sur une ligne,
  lisibles sur le fond sombre, sans chevauchement avec la carte, l'aide ni la
  barre du bas. La vieille ligne « Bois 30 · Pierre 0 » n'est plus là.
- **E3** — Mutations (chacune attrapée : 93 passés, 1 échec, puis restaurée) :
  - M1 `ResourceBar` : mise à jour de l'eau retirée dans `set_values` →
    `eau depuis l'etat (attendu 4, obtenu 0)` ;
  - M2 `Toolbar` : pierre lue dans `planks` → `pierre depuis l'etat (attendu
    1, obtenu 0)`.
  Contrôles après restauration : **94 passés, 0 échec**, code 0. Tailles :
  `resource_bar.gd` 72 lignes, `toolbar.gd` 137.

### Note du résultat (boucle du vault)

- **10/10** : élégance 2 (classe courte, données déclaratives, `setup()`
  idempotent), propreté 2 (aucun ancien libellé supprimé à moitié, `stocks_label`
  entièrement remplacé), cohérence 2 (couleurs reprises de la carte,
  libellés français comme le reste), logique 2 (cinq ressources d'âge 1
  seulement, pas de zéros inutiles), structure 2 (classe dans `ui`, `main.gd`
  inchangé hors appels, plafonds respectés).
- Boucle bornée : aucune correction nécessaire pendant l'exécution ; une
  relance de `str_replace` (erreur d'outil passagère) sans changement de code.

## Temps 6 — Plan de correction / amélioration

- Porte atteinte : barre lisible à l'image, cinq valeurs justes, 94 tests
  verts, 2 mutations attrapées, aucune règle d'âge 2 ou 3.
- Reporté, avec raison :
  - Affichage des valeurs mouvantes (récolte, consommation, pertes) : le
    tick n'existe pas encore, Step212–213. La barre se met déjà à jour à
    chaque changement d'état, donc rien à refaire côté interface.
  - Saison, horloge, jauge de satisfaction : Step213.
  - Icônes dessinées : hors besoin, pastilles de couleur suffisent.
- Clôture : branche `features/godot-resource-hud`, un commit, fiche + STATE
  mis à jour.

## Vérifié

- `godot --headless --path godot --import` → code 0.
- `godot --headless --path godot --script res://tests/run.gd` →
  **94 passés, 0 échec**, code 0.
- Mutations locales (2) → 1 échec chacune, puis restaurées et **94 passés**.
- Capture 1280×800 des vues réelles (`~/.agent-box/game-build.sh shots
  --project godot --name nova --size 1280x800`) regardée : cinq compteurs
  lisibles en haut à gauche (Habitants 5, Nourriture 0, Eau 0, Bois 30,
  Pierre 0).

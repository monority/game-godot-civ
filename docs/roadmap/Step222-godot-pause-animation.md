# Step222 — Godot : la pause fige aussi l'animation (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Demande du propriétaire (2026-12-16), citée : « la pause ne
fonctionne toujours pas ». Branche `features/godot-pause-animation` (empilée
sur `features/godot-governor`, `145a337`), un commit, non poussé.

## Temps 1 — Plan

- **Constat mesuré** : dans une vraie fenêtre 1280×800 (xvfb), la touche
  Espace et le bouton « Pause » arrêtent bien la simulation (`state.tick` et
  les stocks ne bougent plus, `clock.speed = 0`, bouton Pause allumé). Mais
  `WorkerView._process(delta)` continuait d'avancer sa propre horloge
  `_elapsed` : les villageois, porteurs d'eau/nourriture/bois et le marteau
  des ouvriers continuaient de bouger à l'écran pendant la pause. Le joueur
  voit donc la colonie vivre encore.
- **But** : en pause, plus rien ne bouge à l'écran ; à 2× et 4×, l'animation
  suit la vitesse de l'horloge.
- **Règle neuve (rendu seul, aucune règle de jeu)** :
  - `WorkerView.time_scale` (1 par défaut ; 0 = pause, 1 = 1×, 2 = 2×,
    4 = 4×). `_process(delta)` : si `time_scale <= 0`, `advance(0.0)` (met à
    jour les jetons sans avancer l'horloge) ; sinon `advance(delta *
    time_scale)`.
  - `main.gd` : dans `_advance_time`, `worker_view.time_scale =
    float(maxi(0, clock.speed))` avant `clock.advance` (le parent passe avant
    ses enfants dans l'arbre).
- **Fichiers** : `godot/render/worker_view.gd` (296 lignes),
  `godot/main.gd` (300 lignes), `godot/tests/worker_view_test.gd` (+1),
  `godot/tests/scene_test.gd` (+1).
- **Oracles** : aucune règle de simulation touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (145 attendus), mutations attrapées,
  preuve en fenêtre réelle (Espace et bouton Pause : tick et positions figés
  puis reprise), capture 1280×800 regardée, structure verte, commit non
  poussé.
- **Limites dites** : la caméra reste libre en pause (voulu) ; la pause n'est
  pas sauvegardée (pas encore de sauvegarde) ; l'interface ne change pas
  d'apparence hors le bouton Pause allumé.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) le pas de temps de l'animation est
  une propriété du rendu, pas de la simulation ; (2) `main.gd` est à 299
  lignes, garder une seule ligne ajoutée ; (3) tester pause ET vitesse 2×
  dans `worker_view_test`, et le câblage dans `scene_test` ; (4) vérifier avec
  de vrais événements clavier/souris, pas seulement un appel direct.
- Corrections avant exécution : `time_scale` dans `WorkerView`, une ligne dans
  `main.gd`, deux tests, preuve en fenêtre réelle. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-pause-animation` depuis `features/godot-governor`
  (`145a337`), dépôt propre.
- Tests de départ : `tests/run.gd` → **143 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Sources relues : `main.gd` (299 lignes), `worker_view.gd` (291 lignes),
  `time_bar.gd`, `run_clock.gd`, `worker_view_test.gd`, `scene_test.gd`.
- Écarts trouvés :
  - le clic sur « Pause » ne pouvait pas être reproduit en headless (fenêtre
    64×64) : la vérification se fait sous xvfb en 1280×800 avec de vrais
    événements clavier et souris ;
  - `WorkerView._process` avance `_elapsed` sans lire l'horloge : c'est la
    cause visible ; la simulation, elle, était déjà arrêtée ;
  - en pause, un clic de pose doit continuer à mettre à jour les jetons :
    `advance(0.0)` fait le `sync` et le placement sans bouger.

## Temps 3 — Plan de correction

- `WorkerView.time_scale` et branche pause dans `_process` ; une ligne dans
  `main._advance_time` ; tests `test_animation_scale_freezes_tokens_on_pause`
  et `test_pause_freezes_time_and_animation_in_scene`.

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; tests de départ relancés : conformes.

## Temps 5 — Exécution

- Pas 1 : `worker_view.gd` (`time_scale`, branche pause ; 296 lignes).
- Pas 2 : `main.gd` (`worker_view.time_scale` ; 300 lignes).
- Pas 3 : `worker_view_test.gd` (+1), `scene_test.gd` (+1).
- Vérifié : `tests/run.gd` → **145 passés, 0 échec**, code 0 ; `pnpm run
  oracle:godot` → 21 oracles, aucun diff ; `npx eslint tools/godot` → 0 ;
  structure verte.

## Temps 6 — Plan de correction / amélioration

- 2 mutations attrapées puis restaurées (code 1 à chaque) :
  - M1 : animation qui ignore `time_scale` → 1 échec
    (`test_animation_scale_freezes_tokens_on_pause`) ;
  - M2 : la scène ne règle plus `time_scale` → 1 échec
    (`test_pause_freezes_time_and_animation_in_scene`).
- Preuve en fenêtre réelle 1280×800 (xvfb, `gl_compatibility`, vrais
  événements clavier/souris passés au viewport, sonde temporaire non
  commitée) :
  - clic sur « 4× », 1,5 s : `tick = 3`, villageois en
    `(12.34, 0.016, 11.61)` ;
  - touche Espace : `speed = 0`, `time_scale = 0.0` ; 1,5 s plus tard :
    `tick = 3` et villageois en `(12.34, 0.016, 11.61)`, position identique ;
  - seconde pression sur Espace : `tick = 5`, villageois en
    `(12.88, 0.029, 13.31)`, `time_scale = 4.0` : la reprise repart à 4×.
  - capture `/tmp/pause_after.png` regardée : « Tick 3 · Printemps », bouton
    « Pause » allumé en haut à droite (1×, 2×, 4× éteints), 5 habitants,
    30 bois, 0 nourriture, 0 eau, villageois autour du Centre.
- Limites : voir § Temps 1 ; suite possible : sauvegarde de la partie, ou
  pause automatique quand la fenêtre perd le focus.

## Vérifié

- Tests Godot : **145 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 2 mutations attrapées, restaurées, tests verts ensuite.
- Fenêtre réelle 1280×800 : pause par Espace et par clic, tick et animation
  figés, reprise à la vitesse précédente ; capture regardée.
- Structure verte ; `npx eslint tools/godot` 0.

## Note du plan et résultat

- Plan : 9/10 puis corrigé à **10/10**.
- Résultat : **10/10** — cause visible identifiée et corrigée (horloge
  d'animation séparée de la pause), aucune règle touchée, preuve en fenêtre
  réelle, 2 mutations attrapées, limites dites.

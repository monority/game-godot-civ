# Step194 — migration Godot : phase 0, le socle

Décision du propriétaire (2026-12-16) : après l'essai du cube qui tourne dans
l'exécutable Windows, on lance la migration par la phase 0 du plan
(`docs/roadmap/Step193-migration-godot.md`). Choix retenus : stratégie A
(portage complet en GDScript), GDScript seul, rendu Compatibility (OpenGL 3),
phase 0 puis phase 1.

## Ce qui existe

L'essai `features/godot-projet-essai` (`4b80004`) : `godot/project.godot` (NOVA,
Compatibility, 1280×800), une scène `main.tscn` avec caméra, lumière et cube
orange qui tourne, et `export_presets.cfg` (Windows Desktop, Web).

## Ce qui change

- Dossiers de travail dans `godot/` : `content/`, `domain/`, `application/`,
  `render/`, `ui/`, `tests/` (ceux du plan, vides pour l'instant).
- Lanceur de tests sans addon : `godot/tests/run.gd`, lancé par
  `godot --headless --path godot --script res://tests/run.gd`. Code de sortie
  0 si tout passe, 1 sinon. Socle `godot/tests/test_case.gd` (une suite par
  fichier, méthodes `test_*`, assertions `check` / `equal`).
- Deux suites :
  - `structure_test.gd` : dossiers présents, réglages `project.godot` (rendu
    Compatibility, 1280×800, scène principale existante), fichiers ≤ 300 lignes
    et fonctions ≤ 60 lignes dans tout `godot/`.
  - `scene_test.gd` : `main.tscn` se charge et porte une caméra, une lumière
    et un maillage.

## Porte de sortie (phase 0)

- La scène s'ouvre : `main.tscn` se charge sans écran et s'affiche sous Xvfb.
- Un test passe : 4 tests passent, code de sortie 0.
- Une capture montre une forme 3D simple : cube orange dans la capture.

## Vérifié (2026-12-16)

- `godot --headless --path godot --import` : code 0.
- `godot --headless --path godot --script res://tests/run.gd` :
  **4 passés, 0 échecs**, code 0.
- Échec simulé (assertion fausse temporaire) : **code 1**, sortie « FAIL ».
- Capture : `~/.agent-box/game-build.sh shots --project godot --name nova
  --count 2` → 2 PNG 1280×720, GIF et MP4 dans `~/scratch/builds/nova/shots/`;
  la capture lue montre le cube orange sur fond gris.
- Export Windows de l'essai : `nova.exe` 100 Mo, ouvert par le propriétaire
  sur Windows (cube qui tourne).

## Limites

- Aucune règle du jeu n'est encore portée (c'est la phase 1).
- Le compte de lignes et de fonctions lit le texte GDScript (comme le test de
  structure TypeScript), pas un AST : une fonction très indentée ou une ligne
  longue peut lui échapper.
- La capture utilise l'outil du container (`game-build.sh shots`) ; aucun
  script de capture propre au projet n'a été ajouté.

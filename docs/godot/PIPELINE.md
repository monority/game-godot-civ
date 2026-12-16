# Pipeline de travail — lots Godot

Demande du propriétaire (2026-12-16), citée : « Plan - verification - plan de
correction - verification - execution - plan de correction / amélioration et
ainsi de suite ». Cette boucle s'applique à chaque lot de la migration, un lot
= une branche = un commit.

## La boucle en 6 temps

| Temps | Nom | Sortie attendue |
|---|---|---|
| 1 | **Plan** | Dans la fiche du lot : objectif, fichiers, règles portées, tests, commande de vérification, porte de sortie |
| 2 | **Vérification du plan** | Contexte relu (état git, tests de départ verts, source TS citée, limites connues), puis « OK » ou liste d'écarts, avec la preuve (sortie de commande) |
| 3 | **Plan de correction** | Corrections au plan pour chaque écart ; « aucun » si rien |
| 4 | **Vérification du plan corrigé** | Relecture du plan corrigé + relance des tests de départ |
| 5 | **Exécution** | Un pas = un fichier ou un test ; on lance la vérification après chaque pas |
| 6 | **Plan de correction / amélioration** | Lecture des sorties : échec → retour au temps 3 ; dette ou simplification → liste ; sinon clôture (test vert, fiche et STATE mis à jour, commit) |

Après la clôture d'un pas ou du lot, on revient au temps 1 pour le pas suivant.

## Règles

- On ne passe pas au temps suivant sans écrire sa sortie. Une sortie est une
  preuve : commande lancée et résultat observé.
- Avant d'écrire du code, les tests existants sont verts.
- Un test qui échoue arrête l'exécution : on corrige la cause, jamais
  l'assertion.
- Une limite connue se dit dans la fiche ; elle n'est jamais cachée.
- Un lot se termine quand la porte de sortie est prouvée et que la liste
  d'amélioration est vide ou reportée avec sa raison.
- Une dépendance interdite par `docs/roadmap/Step195-architecture-godot.md`
  est un échec du test de structure, pas un débat.

## Commandes utiles

| But | Commande |
|---|---|
| Tests Godot | `godot --headless --path godot --script res://tests/run.gd` |
| Générer les oracles TS | `pnpm run oracle:godot` (`tools/godot/gen-shared-oracle.mjs`, `gen-content-oracle.mjs`, `gen-rules-oracle.mjs` et `gen-storage-oracle.mjs`) |
| Capture | `~/.agent-box/game-build.sh shots --project godot --name nova` |
| Export Windows | `~/.agent-box/game-build.sh build --target win --project godot --name nova` |

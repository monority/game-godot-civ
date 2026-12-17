# Step233 — Godot : décor plus lisible des gisements, âge 1

Pipeline en 6 temps (`docs/godot/PIPELINE.md`). Focus âge 1 uniquement.
Demande du propriétaire : donner au gibier un modèle plus représentatif, et
améliorer aussi les buissons et les autres éléments du décor. Lot de rendu
seul : aucune règle de jeu n'est touchée. Branche
`features/godot-marker-models` (empilée sur `features/godot-governor-balance`,
`e7bd436`), un commit, non poussé.

## Temps 1 — Plan

- **Constat** : dans `MarkerView`, la cueillette est une bille rouge, le
  gibier une bille ambre et la pierre une bille grise. Dans `ForestView`, un
  sapin est un seul cône ; dans `TerrainView`, un rocher est une sphère
  écrasée. Le joueur ne distingue pas un troupeau d'un buisson au premier
  coup d'œil.
- **Objectif** : des formes reconnaissables, toujours en primitives et
  déterministes, sans changer les compteurs ni les règles.
  - **Buisson** : deux masses sombres, une masse claire, quatre baies rouges.
  - **Cerf** : corps allongé, cou incliné, tête, quatre pattes, deux bois
    avec tines, queue claire ; cap dans huit directions selon la graine et la
    case.
  - **Pierre** : un gros rocher et deux petits rochers sombres.
  - **Sapin** : cône bas (jupe) sous le cône haut, même alternance de teinte.
  - **Obstacle** : gros rocher et deux petits rochers d'appoint.
- **Fichiers** : `godot/render/marker_view.gd` (réécrit), `forest_view.gd`,
  `terrain_view.gd`, `godot/tests/render_test.gd`, fiche, `docs/STATE.md`.
- **Tests prévus** : un test neuf compte les buissons, baies, cerfs et tas de
  pierre, vérifie la présence des groupes (`Game`, `GameLegs`, `GameAntlers`,
  `ForageBerries`, `StoneSmall`), la pose du corps (au-dessus du sol, corps
  plus long que haut) et le déterminisme du corps ; le test du monde vérifie
  la jupe des sapins ; le test du terrain vérifie les deux rochers d'appoint.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : 185 tests verts, `--import` 0, oracles sans diff,
  eslint 0, structure verte (≤ 300 lignes, ≤ 60/fonction), 4 mutations
  attrapées puis restaurées, capture 1280 × 800 regardée, fiche, `STATE.md`,
  commit unique non poussé.
- **Limites dites** : décor seul ; le cerf ne s'anime pas et l'aire du
  troupeau n'est pas dessinée ; les compteurs de gisements sont inchangés.

## Temps 2 — Vérification du plan

- Branche `features/godot-marker-models` depuis `features/godot-governor-balance`
  (`e7bd436`), arbre propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **184 passés, 0 échec**, code 0.
- Sources lues : `marker_view.gd`, `forest_view.gd`, `terrain_view.gd`,
  `primitive.gd`, `world_signature.gd`, `render_test.gd`, `world_content.gd`,
  `structure_test.gd`.
- Écart trouvé : en mode sans écran, `MultiMesh.get_instance_transform` rend
  la matrice identité (le serveur de rendu factice ne garde pas le tampon).
  Le test ne peut donc pas relire la pose dans le nœud : une fonction pure
  `MarkerView.deer_body_transform` expose la pose du corps pour le test.

## Temps 3 — Plan de correction

- Ajouter `deer_yaw(key, seed)` et `deer_body_transform(base, key, seed)`
  (fonctions pures) ; `_add_deer` les utilise. Le test vérifie ces fonctions
  et les compteurs de groupes, pas les matrices du MultiMesh.
- `forage_count` est compté dans la boucle (pas de division entière).

## Temps 4 — Vérification du plan corrigé

- Aucune règle TS ni oracle modifié. `marker_view.gd` 171 lignes,
  `render_test.gd` 295 lignes (limite 300), fonctions ≤ 60 lignes.

## Temps 5 — Exécution

- `godot --headless --path godot --import` : code 0.
- `tests/run.gd` : **185 passés, 0 échec**, code 0, 0 `SCRIPT ERROR` ;
  seule erreur attendue `ERROR: type de batiment inconnu : inconnu`.
- `pnpm run oracle:godot` : 21 oracles, aucun diff.
- `npx eslint tools/godot` : 0, code 0.
- 4 mutations attrapées puis restaurées :
  1. zéro baie (`for index in 0`) → test des baies rouge (184/1) ;
  2. corps du cerf non allongé (échelles inversées) → test « corps allonge »
     rouge (184/1) ;
  3. deux pattes au lieu de quatre → test des pattes rouge (184/1) ;
  4. jupe des sapins supprimée → test du monde rouge (184/1).
- Capture 1280 × 800 (`/tmp/markers_after.png`) regardée : un cerf brun avec
  ses bois près de la forêt, des buissons verts à baies rouges, des tas de
  pierres à deux rochers, des sapins en deux étages et des rochers
  d'obstacles groupés.

## Temps 6 — Résultat

- Le décor de l'âge 1 montre maintenant un cerf pour chaque troupeau, un
  buisson à baies pour chaque cueillette, un tas de rochers pour chaque
  pierre, des sapins à deux étages et des obstacles en grappes. Tout reste
  en primitives, déterministe par case et graine, et sans effet sur les
  règles.
- Limites dites : décor seul, aucune animation du gibier, aire du troupeau
  toujours invisible.
- Commit unique sur `features/godot-marker-models`, non poussé.

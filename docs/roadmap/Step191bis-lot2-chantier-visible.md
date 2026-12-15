# Lot 2 — chantier visible (tranche verticale âge 1)

Décision du propriétaire (2026-12-15) : « chantier visible d'abord, loi
inchangée » (voir `docs/game/13-VERTICAL-SLICE-AGE1.md`). Le trajet de
l'ouvrier vient plus tard, avec sa mesure.

## Ce qui existait

Un bâtiment en construction était un fantôme translucide (55 %) sur un carré
ambre. Rien ne montrait qui construisait, ni si le chantier avançait.

## Ce qui change (rendu seul, aucune règle)

- `domain/jobs/manoeuvres.ts` : `mannedSiteIds(state)` renvoie les
  `manoeuvreCount(state)` premiers chantiers dans l'ordre canonique — la même
  liste que le tick utilisait déjà. `advanceConstruction` la lit désormais
  (comportement identique, tests de la loi inchangés).
- `renderer/scene/site.ts` : échafaudage (4 poteaux, 2 rangées de lisses) et un
  petit ouvrier (casque jaune, corps cyan, marteau au bout d'un bras pivotant).
- `renderer/scene/buildings.ts` : l'échafaudage est posé sur chaque chantier ;
  l'ouvrier n'est ajouté que sur un chantier tenu par un manœuvre. Les deux
  sont ajoutés APRÈS `applySiteStyle` : eux restent opaques.
- `renderer/scene/signature.ts` : la présence d'un ouvrier entre dans la
  signature des bâtiments (un chantier qui perd sa main libre est reconstruit).
- `renderer/content.ts`, `loop.ts`, `renderer.ts` : horloge d'affichage seule ;
  le marteau monte et retombe à chaque image. Aucun état de simulation touché.

## Loi

Inchangée : sans main libre, le chantier attend ; avec un manœuvre, portage
(−1) puis construction (−2). Aucun champ de sauvegarde, aucune date ne bouge.

## Vérifié

- `tsc` 0, `eslint .` 0.
- Unit **510 passés / 10 sautés** : `tests/manoeuvres.test.ts` (ordre des
  chantiers avec ouvrier), `tests/scene-signature.test.ts` (perte d'ouvrier →
  signature différente), tests de la loi du chantier inchangés.
- `test:scenarios` **9/9** aux mêmes dates ; `test:audit` **0 trouvaille**
  (80 fichiers / 542 déclarations) ; `build` OK **175,20 kB**.
- Gouverneur inchangé : `ai-age1` porte t38 ; `after-door --houses 32` âge 1
  t38, âge 2 porte t128, âge 3 t132, 192 bouches, satisfaction 92 % ;
  `session-contract` 4/4.
- Écran (Chromium sans tête, `/?view=full`, 1280×800, DPR 2, pause) : Centre
  posé puis maison → échafaudage ambre et ouvrier cyan/casque jaune visibles
  au coin avant, survol « Maison · en construction » ; 3 captures à 120 ms
  d'intervalle différentes (animation) ; sans pause, le chantier passe
  `operational` (left 0) ; aucune erreur console.

## Limites

- Pas de trajet : l'ouvrier apparaît sur le chantier (loi abstraite inchangée).
- L'animation suit l'horloge d'affichage, pas le tick.
- Le cas « chantier sans main libre, donc sans ouvrier » est couvert par le
  test de signature, pas regardé à l'écran.
- Joueur `/` (vue joueur) non regardé pour ce lot ; seul `/?view=full` l'a été.

# Step225 — Godot : eau à l'âge 1 et gouverneur adaptatif

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Retour du propriétaire (2026-12-16), cité : « Il y a un problème
sur l'eau, normalement ça devrait suffire pour l'âge 1, je pense un puits »,
« l'IA construit deux trucs de bois, je comprends pas trop pourquoi », « elle a
mis du temps à mettre le truc de nourriture […] qu'elle s'adapte un peu, et
pas que ce soit écrit dans un scénario ». Branche `features/godot-adaptive-governor`
(empilée sur `features/godot-campfire`, `2c57a64`). **Temps 1 seulement : plan,
pas encore exécuté.**

## Constat mesuré (sonde temporaire, 400 ticks, graine par défaut)

- Ordre réel du gouverneur : t1 cueillette, t2 puits, t3 maison, t4 maison,
  t5 carrière, t6 feu de camp, t9 maison, t19 camp de bûcherons, t31 2e
  cueillette, t34 maison, t39 2e puits, puis t267/t298 cueillettes.
- **Eau** : le puits donne 10 eau/tick (règle TS). Le gouverneur visait 16
  habitants, donc 2 puits. La porte de l'âge 1 est 10 habitants
  (`Step151-stone-age.md` §population à la porte) : à 10, un puits suffit.
- **Bois** : le gouverneur ne pose qu'un camp de bûcherons (jamais deux). Mais
  il dépense le bois de départ (30) en carrière (8), feu (2) et maisons avant
  d'avoir une source de bois : stock à 0 dès t19. Les deux « trucs de bois »
  visibles sont le dépôt de départ (posé par l'ouverture, pas par l'IA) et le
  camp de bûcherons ; la carrière ressemble aussi à une caisse en bois.
- **Nourriture** : la 2e cueillette est voulue dès t19 (9/tick pour 12
  habitants) mais attend t31 faute de bois. La carrière et le feu sont passés
  avant la sécurité alimentaire.

## Temps 1 — Plan

- **Eau (sans toucher aux règles TS)** : `Governor.MAX_POPULATION` passe de
  16 à 10 (porte de l'âge 1 ; paramétrable). À 10 habitants : 1 puits
  (10 eau/tick), le nombre de maisons nécessaires (la capacité par maison
  monte avec les paliers), la nourriture couverte. Aucune règle de production
  d'eau modifiée, oracles intacts.
- **Gouverneur adaptatif (procédural, déterministe)** : remplacer la liste
  fixe d'étapes et ses seuils par un **score de besoin calculé chaque tour** :
  - module neuf `godot/application/governor/governor_score.gd`
    (`GovernorScore.candidates(state, cap)`), `governor.gd` plus mince ;
  - pour chaque bâtiment posable de l'âge 1 (`BuildingCatalog.age_one_tools`,
    Centre exclu) : site trouvé par `SiteFinder`, faisable si le stock couvre
    le coût (bois, pierre), si une main est libre (emplois des postes décidés
    < population visée), et si le gisement atteint existe pour les postes de
    nourriture / bois / pierre ;
  - score = manque réel lu dans l'état : nourriture (`target -
    food_supply_per_tick` et réserve de terre), eau (`target -
    planned_water_per_tick`), toit (`target - planned_beds`), bois
    (revenu de bois nul ou stock sous la réserve des coûts à venir), pierre
    (stock sous les besoins des constructions voulues), confort (feu,
    guérisseur plus tard) seulement quand nourriture/eau/toit sont couverts ;
  - garde-fou bois : si aucun camp de bûcherons n'existe, il passe avant
    toute dépense de bois non vitale (nourriture/eau) ;
  - départage déterministe : plus fort score, puis ordre fixe du catalogue,
    puis case canonique de `SiteFinder`. Aucun tirage.
- **Fichiers** : `godot/application/governor/governor.gd`,
  `governor_score.gd` (neufs ou modifiés), `colony_reads.gd` si besoin d'une
  lecture de revenu de bois ; tests `governor_test.gd` (mise à jour des
  attentes 16→10, 2 puits→1 puits, maisons et cueillettes recalculées,
  plus tests d'adaptation :
  ouverture avec puits déjà posé, stock de bois bas, bois déjà en réserve,
  alimentation abondante), `run.gd` si fichier neuf.
- **Tests d'adaptation prévus** : village 400 ticks → 10 habitants, 1 puits
  exactement, 0 violation d'audit, bois jamais bloqué au point de retarder la
  nourriture (première source de bois avant épuisement), nourriture couverte
  à chaque tick après le démarrage ; partie qui commence avec un puits →
  aucun second puits ; partie avec 60 bois → pas de dépense inutile.
- **Oracles** : 21 fichiers sans diff.
- **Porte de sortie** : tests verts, `--import` 0, oracles 21 sans diff,
  `eslint` 0, structure verte, 4 mutations attrapées (cible 16 au lieu de 10,
  score qui ignore le manque de nourriture, bois dépensé sans source de bois,
  poste construit sans main libre), sonde 400 ticks + capture 1280×800
  regardées, fiche complétée, ligne `STATE.md`, commit unique non poussé.
- **Limites dites** : à l'âge 1 le puits reste la règle du jeu (les hommes de
  Cro-Magnon de NOVA boivent au puits ; une source naturelle rivière/source
  serait une mécanique Godot séparée, à planifier plus tard) ; un puits = 10
  habitants, la croissance au-delà de 10 attend un second puits ou l'âge 2 ;
  une pose par tick ; pas de sauvegarde.

### Note du plan (boucle du vault)

- **9/10**. Critiques : (1) ne pas se contenter de réordonner une liste écrite
  en dur : le choix doit lire l'état (stocks, revenus, mains libres) ; (2) ne
  pas toucher aux règles TS de l'eau, seulement la cible du gouverneur ;
  (3) les tests d'adaptation doivent varier l'état de départ, pas seulement
  rejouer l'ouverture ; (4) vérifier que le passage à 10 habitants ne casse
  pas la promesse de survie ni la satisfaction.
- Corrections : scoring par état, cible 10 sans toucher au puits, tests
  d'état variés, sonde de 400 ticks. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-adaptive-governor` depuis `features/godot-campfire`
  (`2c57a64`), dépôt propre.
- Tests de départ : `tests/run.gd` → **150 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Écarts trouvés :
  - une maison donne 4 lits : avec un plafond de 10, la 3e maison porterait
    la capacité à 12 (2 puits). Le gouverneur n'ajoute donc une maison que si
    `lits prévus + 4 <= plafond` : 2 maisons, 8 habitants, 1 puits ;
  - la cible `population + 1` dépassait les lits disponibles à 8 habitants
    (sans 3e maison) : la cible retombe sur la population quand aucun lit ne
    peut plus être ajouté ;
  - le renouvellement de la cueillette (terre basse) déclenchait des camps de
    chasseurs en série : il ne se fait plus que si le surplus de nourriture
    est faible (`supply <= target + 4`) ;
  - la garde du bois doit rester sous la nourriture et l'eau en urgence :
    score de la carrière et du camp = `320 + (18 - bois)`.

## Temps 3 — Plan de correction

- `godot/application/governor/governor_score.gd` (neuf, 166 lignes) :
  `GovernorScore.choose` lit les manques (nourriture, eau, lits, terre,
  bois bas, mains libres, place en lits) et note chaque type du catalogue ;
  `governor.gd` (65 lignes) audite, appelle `choose`, pose route et bâtiment ;
  `MAX_POPULATION = 10`.
- Tests : `governor_test.gd` (village 400 ticks : 8 habitants, 2 maisons,
  1 puits, feu, carrière, camp, nourriture couverte, eau > 0), nouveau
  `governor_adaptive_test.gd` (puits et feu déjà posés, 60 bois au départ,
  aucune main libre), `run.gd`.

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; structure : `governor_score.gd` 166 lignes,
  `governor.gd` 65, `governor_test.gd` 260, `governor_adaptive_test.gd` 62.

## Temps 5 — Exécution

- Pas 1 : `governor_score.gd` + `governor.gd` (adaptatif, cible 10).
- Pas 2 : tests mis à jour et neufs, sonde 400 ticks : ordre t1
  cueillette, t2 puits, t3/t4 maisons, t5 carrière, t19 camp de bûcherons,
  t20 feu ; fin tick 400 : 8 habitants, satisfaction 100, 1 puits, 2 maisons,
  1 camp, 1 carrière, 1 feu, 1 cueillette, 0 violation.
- Vérifié : `tests/run.gd` → **153 passés, 0 échec**, code 0 ; `pnpm run
  oracle:godot` → 21 oracles, aucun diff ; `npx eslint tools/godot` → 0.

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 : plafond 16 au lieu de 10 → 2 échecs ;
  - M2 : besoin de nourriture toujours ignoré → 5 échecs ;
  - M3 : garde du bois désactivée → 3 échecs ;
  - M4 : contrôle des mains libres retiré → 1 échec.
- Capture réelle 1280×800 (xvfb, `gl_compatibility`, sonde temporaire) :
  tick 39, 8 habitants, 49 nourriture, 82 eau, 10 bois, 40 pierre,
  satisfaction 100/100, 9 bâtiments, 1 puits ; statut « Gouverneur pose :
  Feu de camp (13,11). ».
- Limites : voir § Temps 1 ; avec des maisons de 4 lits et un plafond de 10,
  le village tient 8 habitants (2 maisons) et 1 puits (10 eau/tick) ; la
  croissance au-delà demande un 2e puits ou l'âge 2 ; une source naturelle
  (rivière) reste une mécanique séparée à planifier ; pas de sauvegarde.

## Vérifié

- Tests Godot : **153 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Sonde 400 ticks : 8 habitants, 1 puits, 0 violation, satisfaction 100.
- Capture 1280×800 regardée : 1 puits, 2 maisons, feu de camp, 8 habitants.
- Structure verte ; `npx eslint tools/godot` 0.

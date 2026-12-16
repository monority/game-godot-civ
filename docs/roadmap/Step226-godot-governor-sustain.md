# Step226 — Godot : le gouverneur cherche d'autres terres et vérifie son code

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Retour du propriétaire (2026-12-16), cité : « le gouverneur ne va
pas chercher d'autres nourritures si stock épuisé / cueillette épuisé.
Ensuite on verifie code avec audit / diagnostic / fonctions modulaires
structure / intelligence ». Branche `features/godot-governor-sustain`
(empilée sur `features/godot-adaptive-governor`, `142f547`). Un commit, non
poussé.

## Temps 1 — Plan

- **Constat mesuré** (sonde 1200 ticks) : à t~620 la nourriture tombe à 0 et
  la population baisse de 8 à 3. À t950 : 30 800 unités de terre/gibier
  restent sur la carte, 19 gisements non vides, mais `SiteFinder` ne trouve
  aucun site : `wood = 0` et tous les postes de nourriture existants ont une
  terre à portée à 0. Le gouverneur ne remplace ni un poste mort ni sa source
  de bois épuisée.
- **Causes** :
  - un poste de nourriture ou un camp dont la terre / le bois à portée est
    épuisé reste posé, prend une main (`_has_hands` bloquait tout nouveau
    poste quand emplois = population) et ne produit plus ;
  - le stock de bois peut tomber à 0 quand les gisements voisins du camp sont
    vidés : le gouverneur ne veut plus de camp (un seul camp par type) ;
  - le renouvellement de cueillette se déclenchait aussi avec un stock plein
    (série de camps de chasseurs à t267–t332), ce qui épuisait la terre pour
    rien ;
  - la chasse passait avant la cueillette (rendement plus fort), ce qui
    usait les troupeaux mobiles plus vite que la terre fixe.
- **Règles neuves (application seule, aucune règle TS touchée)** :
  - `ColonyReads.wood_per_tick` et `wood_camp_has_wood` : un camp compte
    encore s'il atteint un gisement de bois voisin non vide ;
  - `GovernorScore` : `wood_low` = stock < 18 ET plus aucun bois mobilisable ;
    `_cleanup` abandonne un poste de nourriture opérationnel à terre à portée
    nulle quand la nourriture manque (ou renouvellement) et un camp de
    bûcherons opérationnel sans bois voisin quand le bois manque ; action
    `abandon`, ligne `Gouverneur abandonne : <nom> (x,y).` ;
  - cueillette et chasse reçoivent le même score : l'ordre du catalogue garde
    la cueillette d'abord (terre fixe) ; la chasse prend le relais quand plus
    aucune terre de cueillette n'est atteignable ;
  - `renew_food` demande aussi un stock bas (`food < population`) ;
  - `governor.gd` efface le bâtiment abandonné (`state.buildings.erase`).
- **Fichiers** : `godot/application/governor/{colony_reads,governor_score,governor}.gd`,
  `godot/ui/action_copy.gd`, `godot/tests/governor_adaptive_test.gd`.
- **Tests prévus** (+4) : cueillette épuisée + stock 0 → abandon puis nouvelle
  hutte sur terre fraîche ; camp de bois épuisé + bois bas → abandon puis
  nouveau camp ; stock plein → pas de nouvelle cueillette ; partie de 900
  ticks : 0 violation, jamais sans nourriture après le démarrage, 8
  habitants tenus, au moins un poste abandonné.
- **Oracles** : 21 fichiers sans diff. **Porte de sortie** : tests verts
  (157 attendus), `--import` 0, oracles 21 sans diff, `eslint` 0, structure
  verte, 4 mutations attrapées, audit de code chiffré (lignes, fonctions,
  modules), sonde 2000 ticks, fiche + `STATE.md`, commit non poussé.
- **Limites dites** : abandon = poste mort retiré sans remboursement (décision
  du gouverneur, pas une commande joueur) ; âge 1 reste fini à très long
  terme (terre et bois finis, la ferme est à l'âge 2) ; interface inchangée
  hors ligne d'abandon.

### Note du plan (boucle du vault)

- **9/10**. Critiques : (1) ne pas changer les règles TS (dotation, terre) :
  l'abandon est une décision du gouverneur, hors domaine ; (2) vérifier
  qu'un poste abandonné ne casse pas l'audit ni les usages (référence par
  identifiant) ; (3) tester le stock plein pour empêcher la sur-récolte ;
  (4) audit chiffré demandé par le propriétaire, à joindre à la fiche.
- Corrections : abandon dans la couche gouverneur uniquement, tests des deux
  mondes (poste mort, stock haut), audit chiffré. Relecture : **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-governor-sustain` depuis
  `features/godot-adaptive-governor` (`142f547`).
- Tests de départ : `tests/run.gd` → **153 passés, 0 échec**, code 0.
- Oracles de départ : 21 fichiers, aucun diff.
- Écart trouvé : dans le test de camp, l'identifiant `building-3` n'était pas
  garanti ; le test cherche le bâtiment par type et vérifie la pose.

## Temps 3 — Plan de correction

- Abandon des postes morts (nourriture et bois), lecture du bois réel
  `wood_per_tick`, garde du stock pour le renouvellement, cueillette avant
  chasse à score égal.

## Temps 4 — Vérification du plan corrigé

- `--import` code 0 ; structure : `governor_score.gd` 226 lignes,
  `colony_reads.gd` 105, `governor.gd` 69, `action_copy.gd` 102,
  `governor_adaptive_test.gd` 156 → 171 (≤ 300).

## Temps 5 — Exécution

- Pas 1 : `colony_reads.gd` (`wood_per_tick`, `wood_camp_has_wood`) ;
  `governor_score.gd` (`_cleanup`, `_dead_food_post`, `_dead_lumber_camp`,
  `_abandon`, score nourriture égal) ; `governor.gd` (effacement) ;
  `action_copy.gd` (ligne d'abandon).
- Pas 2 : tests neufs (4) dans `governor_adaptive_test.gd`.
- Vérifié : `tests/run.gd` → **157 passés, 0 échec**, code 0 ; `pnpm run
  oracle:godot` → 21 oracles, aucun diff ; `npx eslint tools/godot` → 0.

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées (1 à 3 échecs chacune) : nettoyage
  désactivé (3 échecs), garde de stock retirée (1), camp mort ignoré (2),
  effacement d'abandon retiré (3).
- Sonde 2000 ticks (temporaire, non commitée) : 8 habitants tenus, 0
  violation d'audit, jamais sans nourriture après t3, satisfaction 100 ;
  actions : 7 huttes posées, 6 camps posés, 5 huttes et 5 camps abandonnés
  puis remplacés sur des terres / bois frais.
- Audit de code demandé :

  | Module | Lignes | Fonctions | Plus longue |
  |---|---|---|---|
  | `governor.gd` | 69 | 4 | `play_turn` (19) |
  | `governor_score.gd` | 226 | 13 | `_read_needs` (27) |
  | `colony_reads.gd` | 105 | 11 | `food_per_tick` (15) |
  | `site_finder.gd` | 137 | 11 | `find` (17) |
  | `game_audit.gd` | 113 | 7 | `_check_buildings` (28) |
  | `governor_runner.gd` | 38 | 2 | `toggle` (12) |
  | `action_copy.gd` | 102 | 10 | `price_label` (13) |

  - **Structure** : tous les fichiers ≤ 300 lignes, toutes les fonctions
    ≤ 60 lignes (test de structure vert) ; aucun accès direct à
    `BuildingContent.DEFINITIONS` hors catalogue.
  - **Modules** : lecture (`ColonyReads`), notation/choix (`GovernorScore`),
    case (`SiteFinder`), santé (`GameAudit`), exécution (`Governor` /
    `GovernorRunner`), textes (`ActionCopy`) ; chaque fichier a une seule
    responsabilité.
  - **Intelligence** : décisions lues sur l'état (stock, terre à portée,
    bois mobilisable, mains libres, place en lits), aucune liste fixe, aucun
    tirage ; tests d'adaptation avec états de départ variés ; sur 2000 ticks,
    remplace ses postes morts et tient le village.
- Limites : voir § Temps 1 ; pas de capture refaite (aucun changement visuel,
  seule une ligne de texte d'abandon est ajoutée).

## Vérifié

- Tests Godot : **157 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Sonde 2000 ticks : 8 habitants, 0 violation, jamais sans nourriture après
  le démarrage, postes morts abandonnés et remplacés.
- Audit : modules courts, fonctions ≤ 60 lignes, structure verte,
  `eslint` 0.

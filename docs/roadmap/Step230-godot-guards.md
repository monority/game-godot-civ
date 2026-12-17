# Step230 — Godot : garde-fous de structure et audit de partie (âge 1)

Pipeline en 6 temps (`docs/godot/PIPELINE.md`) + boucle qualité du vault
(`/home/agent/vault/03-Rules/design-quality-pipeline.md`). Focus âge 1
uniquement. Suite de l'audit de code du 17 décembre 2026 (priorité 4) :
la garde des couches ne voyait pas les appels par `class_name`, la limite
des fonctions ignorait les méthodes des classes internes, et `GameAudit` ne
vérifiait ni `herbs`, ni `shipments`, ni les bornes hautes des stocks.
Branche `features/godot-guards` (empilée sur `features/godot-governor-reads`,
`b1a04e5`), un commit, non poussé.

## Temps 1 — Plan

- **Objectif** : trois garde-fous plus justes.
  1. `structure_test.gd` refuse une dépendance de couche écrite par
     `class_name` (exemple : un fichier `application` qui cite `ActionCopy`
     ou un fichier `domain` qui cite `Governor`). La lecture ignore les
     commentaires et les chaînes (un libellé « Satisfaction 70 % » n'est pas
     une dépendance). La garde des chemins `res://` reste en place.
  2. `structure_test.gd` mesure aussi les méthodes des classes internes
     (lignes `func` / `static func` indentées) : une méthode de plus de
     60 lignes est refusée comme une fonction de premier niveau.
  3. `GameAudit.check` vérifie :
     - `state.herbs >= 0` ;
     - chaque colis de `state.shipments` : nature `water` ou `food`,
       quantité > 0, trajet > 0, case d'origine dans les bornes ;
     - les bornes hautes des stocks : `food` ≤ `Storage.food_capacity`,
       `water` ≤ `Storage.water_capacity`, `wood` / `stone` / `planks` ≤
       `Storage.material_capacity` (lues dans le domaine, aucune constante
       en dur).
- **Violation découverte par la garde neuve** : `GovernorRunner`
  (`application/governor/governor_runner.gd`) appelle `ActionCopy` (`ui`),
  donc une couche basse cite une couche haute. Correction : déplacer
  `governor_runner.gd` (et son `.uid`) dans `godot/ui/`. Le runner ne porte
  aucune règle : il bascule le gouverneur, joue un tour et rend la ligne
  joueur. La couche `ui` peut citer `application`, `domain` et `ui`.
- **Fichiers** : `godot/tests/structure_test.gd`,
  `godot/application/governor/game_audit.gd`,
  `godot/ui/governor_runner.gd` (déplacé),
  `godot/tests/game_audit_test.gd` (neuf), `godot/tests/run.gd`,
  `docs/roadmap/Step195-architecture-godot.md` §6, fiche et
  `docs/STATE.md`.
- **Règles neuves (Godot seul)** : aucune règle TS modifiée, aucun oracle
  touché. Lecture seule dans `GameAudit` ; messages de violation dans
  l'ordre fixe (stocks, colis dans l'ordre du tableau).
- **Tests prévus** :
  - `GameAudit` : état sain → vide ; stock au-dessus du plafond de stockage
    (nourriture, eau, bois, pierre, planches) signalé ; `herbs` négatif
    signalé ; colis invalides (nature inconnue, quantité nulle, trajet nul,
    hors carte) signalés ; colis valide accepté.
  - Structure : le test de couches par `class_name` (nouveau) et la mesure
    des méthodes internes sont prouvés par mutation (fichier temporaire ou
    méthode interne allongée), puis restaurés.
- **Oracles** : aucune règle TS touchée ; 21 fichiers sans diff.
- **Porte de sortie** : tests Godot verts (178), `--import` 0,
  `pnpm run oracle:godot` 21 sans diff, `npx eslint tools/godot` 0,
  structure verte (≤ 300 lignes/fichier, ≤ 60/fonction), 4 mutations
  attrapées puis restaurées, fiche complétée (temps 2–6), ligne `STATE.md`,
  commit unique non poussé. Aucune capture : pas de changement d'interface.
- **Limites dites** : la garde des couches lit le texte hors chaînes et
  commentaires, sans analyse sémantique (un nom de classe dans un code
  inactif compte) ; `GameAudit` valide chaque colis champ par champ, sans
  vérifier qu'un poste correspondant existe encore ; un colis avec
  `ticks_left > 0` hors saison est accepté ; pas de sauvegarde.

### Note du plan (boucle du vault)

- Première note : **9/10**. Critiques : (1) une garde qui lit les chaînes
  crie sur des libellés (« Satisfaction 70 % », « Population 20 » dans
  `progression_content.gd`) : retirer commentaires et chaînes avant de
  chercher les noms ; (2) la garde neuve révèle une vraie violation
  (`GovernorRunner` → `ActionCopy`) : ne pas relâcher la règle ni déplacer
  `ActionCopy` vers `application` (les textes joueur restent dans `ui`) ;
  déplacer le runner, adaptateur de texte sans règle, dans `ui/` ;
  (3) le parseur de fonctions doit garder la fin sur ligne non vide
  d'indentation inférieure ou égale, sinon une méthode interne avale la
  suite du fichier ; (4) les plafonds viennent de `Storage` et non de
  nombres en dur ; les colis sont lus sans exception, dans l'ordre du
  tableau ; (5) les tests d'audit vont dans une suite neuve
  `game_audit_test.gd` (ne pas allonger `governor_test.gd`, 269 lignes).
- Corrections : `_code_without_strings` (guillemets simples et doubles,
  échappements, commentaires) ; `_class_layers` + regex `\bNom\b` ;
  `_check_functions` avec indentation de départ ; déplacement de
  `governor_runner.gd` dans `ui/` ; `_check_caps`, `herbs`,
  `_check_shipments` ; suite `game_audit_test.gd` (2 tests). Relecture :
  **10/10**.

## Temps 2 — Vérification du plan

- Branche `features/godot-guards` depuis `features/godot-governor-reads`
  (`b1a04e5`), arbre de travail propre hors bilan non suivi.
- Tests de départ : `tests/run.gd` → **175 passés, 0 échec**, code 0 (sortie
  du même jour sur le même `HEAD`, aucun code modifié depuis).
- Oracles de départ : 21 fichiers, aucun diff (`pnpm run oracle:godot`).
- Source lue :
  - `structure_test.gd` ne cherche que les chemins `res://.../` ; il ignore
    les références par `class_name`. Son détecteur de fonction ne regarde
    que les lignes `func` / `static func` sans indentation.
  - `GameAudit._check_stocks` ne vérifie que `value < 0` ; `_check_colony`
    ne lit pas `state.herbs` ; aucun contrôle de `state.shipments` ni de
    plafond de stockage.
  - `GoodsShipment` porte `kind`, `amount`, `x`, `y`, `ticks_left` ;
    `GoodsDelivery.send` n'envoie un colis que pour un délai > 0 et
    `advance_shipments` retire les colis échus.
  - `Storage.food_capacity`, `water_capacity`, `material_capacity` lisent
    `Rules.storage` et les bâtiments opérationnels actifs.
- Écarts trouvés :
  - une référence par `class_name` existe déjà entre couches :
    `application/governor/governor_runner.gd` cite `ActionCopy` (`ui`) ;
    le plan la corrige par déplacement du runner dans `ui/` ;
  - les libellés de `progression_content.gd` citent des mots qui sont aussi
    des noms de classes (`Satisfaction`, `Population`) : la garde doit
    ignorer les chaînes ;
  - `governor_test.gd` fixe `state.resources.wood = 60` et
    `state.resources.food = 100` : les plafonds réels (150 + dépôt, 600)
    les acceptent, aucun test existant ne devient malade ;
  - aucun fichier de couche ne dépasse 300 lignes ni aucune méthode interne
    60 lignes au départ.

## Temps 3 — Plan de correction

- Aucun écart bloquant. Précision : `governor_runner.gd` garde son
  `class_name` et son contenu ; seul son dossier change (`ui/` au lieu de
  `application/governor/`). La doc d'architecture §6 est mise à jour : la
  garde lit aussi les `class_name` et mesure les méthodes internes.
- Tests d'audit : `game_audit_test.gd` (bornes hautes des cinq stocks +
  herbes négatives ; colis valides et invalides), inscrit dans `run.gd`.

## Temps 4 — Vérification du plan corrigé

- Relecture : aucune règle TS ni oracle modifié ; `structure_test.gd` reste
  sous 300 lignes et chaque fonction sous 60 lignes ; ordre des violations
  déterministe ; déplacement du runner compatible avec `main.gd` et les
  tests (résolution par `class_name`).
- Tests de départ relancés : 175 verts.

## Temps 5 — Exécution

- Pas 1 : `structure_test.gd` — `_check_functions` tient compte de
  l'indentation (méthodes des classes internes mesurées comme les
  fonctions de premier niveau) ; `test_layers_do_not_use_upward_classes`,
  `_class_layers` et `_code_without_strings` (guillemets simples et
  doubles, échappements, commentaires) ; nom de fonction nettoyé dans les
  messages (`strip_edges`).
- Pas 2 : déplacement `git mv` de `governor_runner.gd` et son `.uid` de
  `godot/application/governor/` vers `godot/ui/` : la garde neuve a révélé
  que le runner (application) citait `ActionCopy` (ui). Le runner ne porte
  aucune règle ; `ui` peut citer `application`, `domain` et `ui`.
- Pas 3 : `game_audit.gd` — `state.herbs < 0` signalé ; `_check_stock_caps`
  lit `Storage.food_capacity`, `water_capacity`, `material_capacity` ;
  `_check_shipments` valide nature (`water`/`food`), quantité > 0, trajet
  > 0, origine dans les bornes ; appel dans `check`.
- Pas 4 : `game_audit_test.gd` (2 tests), `run.gd`, `--import` (uid).
- Vérification : **178 passés, 0 échec**, code 0, aucune erreur de script
  (seule ligne `ERROR:` : « type de batiment inconnu : inconnu », attendue
  par un test). `pnpm run oracle:godot` → 21 fichiers, aucun diff ;
  `npx eslint tools/godot` → 0 ; structure verte (`structure_test` 153,
  `game_audit` 150, `game_audit_test` 63, `governor_runner` 37 ; fonctions
  ≤ 60 lignes).

## Temps 6 — Plan de correction / amélioration

- 4 mutations attrapées puis restaurées :
  - M1 `_code_without_strings` rend le texte brut → 177 passés, 1 échec
    (4 faux positifs sur des libellés : `difficulty_content` `Rules`,
    `progression_content` `Population` et `Satisfaction`,
    `world_content` `World`) ;
  - M2 référence montante par `class_name` ajoutée dans
    `application/governor/governor.gd` (`var _probe: ActionCopy`) → 177
    passés, 1 échec (« cite ActionCopy (couche ui) ») ;
  - M3 méthode interne de 62 lignes ajoutée dans `StorageRules` → 177
    passés, 1 échec (`rules.gd:_long : 63 lignes`) ;
  - M4 contrôles neufs d'audit retirés → 176 passés, 2 échecs (10
    vérifications : 5 plafonds, herbes, 4 colis).
- Re-vérifié après restauration : **178 passés, 0 échec**, oracles sans
  diff, eslint 0.
- Limites dites : la garde des couches lit le texte hors chaînes et
  commentaires, sans analyse sémantique ; `GameAudit` valide chaque colis
  champ par champ, sans vérifier qu'un poste correspondant existe encore ;
  pas de capture : aucun changement d'interface ; pas de sauvegarde.
- Note du plan : 9/10 puis 10/10 après corrections ; note du résultat :
  **10/10** (élégance 2, propreté 2, cohérence 2, logique 2, structure 2).

## Vérifié

- Tests Godot : **178 passés, 0 échec**, code 0.
- Oracles : 21 fichiers, aucun diff. `npx eslint tools/godot` : 0.
- 4 mutations attrapées, restaurées, tests verts ensuite.
- Structure verte, aucune erreur de script, aucun changement d'interface.

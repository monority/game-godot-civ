# Step191 — la ressource n'est plus la cellule (note de conception, 2026-12-15)

> **Statut : LOT 1 LIVRÉ (le gibier mobile, 15/12) ; lots 2–4 (cueillette qui
> s'étend, montagne, entité générale) restent PLANNED.**

## 1. La demande, citée

- 2026-12-15 : « il faudra prévoir que tout n'est pas par les cellules. en gros
  le gibier bouge / les cueillettes peuvent s'étendre avec une possibilité
  aléatoire dans une fourchette. Les éléments ne sont pas fixés à la cellule
  (forêt + gisement de pierre = montagne). »

## 2. Où en est le jeu aujourd'hui (lu, pas supposé)

| Question | Réponse lue | Où |
|---|---|---|
| Comment vit une ressource ? | **par cellule** : trois tables indexées par clé `x,y` (`woodDeposits`, `stoneDeposits`, `foodDeposits`), chaque entrée `{ remaining, capacity, kind? }` | `domain/simulation/state.ts`, `domain/world/deposits.ts` |
| Le gibier ? | une **cellule fixe** de 800 qui repousse sur place au-dessus d'un quart laissé (Step190) | `content/gathering.ts`, `content/world.ts` |
| La cueillette ? | une cellule fixe de 2 000 qui repousse sur place, sans s'étendre | `domain/production/gathering.ts` |
| Bois et pierre ? | deux dépôts **séparés**, chacun sur ses propres cellules ; aucune notion de « montagne » | `content/world.ts` |
| Qui lit des cellules ? | l'extraction, les portées, le survol, l'inspection, le rendu, la signature de scène, les refus de pose (« une case porte déjà un dépôt ») et la sauvegarde | `domain/production/*`, `app/inspection.ts`, `renderer/scene/deposits.ts`, `application/persistence/sections/world.ts` |
| Le hasard ? | déjà **déterministe** : `createRng` (mulberry32) et `hashString`, tirages purs (graine, indice) comme les événements | `domain/shared/rng.ts`, `domain/events/events.ts` |

## 3. Ce que la demande change, plus tard

1. **L'élément de monde devient l'entité** (forêt, montagne, terrain de
   cueillette, gibier) : il a un type, une position ou une aire, un stock. La
   cellule devient une **lecture** de cet élément, plus sa source.
2. **Le gibier bouge** : le troupeau se déplace dans une fourchette (rayon)
   autour de son aire. La reproduction de Step190 reste. Question ouverte : le
   camp de chasseurs atteint-il un troupeau mobile, ou faut-il le déplacer ?
3. **La cueillette s'étend** : un terrain peut gagner une cellule voisine avec
   une **possibilité aléatoire dans une fourchette** (probabilité, intervalle ou
   rayon à fixer par mesure).
4. **La montagne** : une seule entité porte **forêt (bois) et pierre** sur la
   même aire ; on ne pose plus deux dépôts côte à côte pour dire « montagne ».

## 4. Contraintes non négociables

- **Déterminisme (ADR-002/005/007)** : tout tirage de déplacement ou d'expansion
  est une **fonction pure** de (graine du monde, tick, identifiant de l'élément)
  avec `createRng`. Jamais `Math.random`. Rejouer la même graine redonne la même
  carte, les mêmes déplacements, les mêmes expansions. Les fourchettes (min/max)
  sont du contenu et peuvent devenir un levier de difficulté.
- **Sauvegarde** : les tables par cellule ne suffisent plus pour des entités
  mobiles ou extensibles → **nouvelle version de sauvegarde et migration** à
  décider (une ancienne partie doit se relire sans perte).
- **Rendu, survol, inspection, aperçu de pose** : lire l'élément, pas la case.
- **Tests à relire** : les cas « cellule » de Step183 et Step190 (seuil de
  reproduction, gibier sans autre sol que la cellule) devront être re-ciblés
  sur l'entité, avec leur cause.

## 5. Questions laissées au propriétaire

1. **Ordre** : gibier mobile d'abord ? cueillette qui s'étend ? montagne ?
2. **Fourchettes** : rayon et fréquence du gibier, chances et intervalle
   d'expansion de la cueillette (à mesurer, pas devinés).
3. **Montagne** : remplace-t-elle les cellules bois + pierre de la carte livrée,
   ou est-ce un type de terrain en plus ?
4. **Chasse** : le camp suit-il le troupeau, ou le joueur déplace-t-il le camp ?

## 6. Lot 1 livré — le gibier mobile (2026-12-15)

- **Loi** (`src/domain/world/herds.ts`, constantes dans `src/content/gathering.ts`) :
  un terrain de gibier porte une `home` (son aire ; absente = la case courante).
  Toutes les `GAME_HERD_MOVE_EVERY = 10` ticks, chaque troupeau vivant
  (`remaining > 0`) tente un pas avec `GAME_HERD_MOVE_CHANCE = 0,5` : une case
  orthogonale libre, à distance de Manhattan `≤ GAME_HERD_RANGE = 2` de son
  aire, ni bloquée, ni route, ni bâtiment, ni aucun dépôt. Le tirage est pur :
  `createRng(hashString(seed + "|herd|" + home + "|" + tick) ^ 0x68e2d)`. Le stock
  (`remaining`, `capacity`) suit le troupeau. Un troupeau vidé ne bouge plus.
- **Tick** : `moveGameHerds(state)` est appelé par `advanceLand(state)` dans
  `runHarvest`, juste après `regrowFoodGrounds`.
- **Sauvegarde** : champ `home` optionnel sur le gibier seul, `SAVE_VERSION = 29`
  inchangée (absent = case courante, même précédent que `kind`, Step183).
- **Joueur de référence** : `tests/selfplay.growth.ts` cherche le terrain de la
  hutte dans la cueillette seule (`foodGroundsOfKind(state.foodDeposits,
  "forage")`). Loi du jeu : une hutte ne voit pas le gibier. En passant toute
  la table, le joueur posait une hutte à côté du gibier, qui repartait au pas
  suivant. Lignes de référence : `after-door` âge 1 t120, âge 2 t126, âge 3
  t214, 192 bouches ; fin de fenêtre 103 bâtiments, 71 nourriture, 231 685 $
  (au lieu de 102 / 132 / 231 820 : les huttes ne se posent plus près du
  gibier) ; `ai-age1` t47 ; porte du contrat et grille Step048 inchangées.
- **Gouverneur (village seulement)** : à l'âge 1, le joueur de référence pose
  d'abord un camp de chasseurs à côté de l'AIRE d'un troupeau vivant (pas de sa
  case du moment), un camp par aire (`tests/selfplay.hunting.ts`) ; sans gibier
  joignable ou sans pierre, il retombe sur la hutte. Les camps comptent comme
  postes de nourriture (`foodPostsBuilt`, seuls les camps actifs comptent),
  restent actifs tant que les fermes ne couvrent pas (un troupeau peut revenir
  dans leur portée) et sont retirés à l'âge 2 quand les fermes couvrent. Un
  camp dont l'aire est vidée est déplacé vers une autre aire vivante sans camp
  (`relocateEmptyHuntingCamp`), ou éteint s'il n'y a plus de gibier. Le joueur
  D2 ne chasse pas : ses pins ne bougent pas.
- **Lignes du gouverneur** : contrat de session `ready@38`, 32 bouches,
  2 camps staffés (échéance resserrée 120 → 38 avec sa cause) ; `ai-age1`
  t47 → **t38** ; `after-door --houses 32` âge 1 **t38** (au lieu de t120),
  âge 2 t39 → t128, âge 3 dès **t132** (au lieu de t214), 192 bouches,
  105 bâtiments, satisfaction min 84 % / 92 %, aucune perte ; `ai-bilan` :
  portes âge 1 t30–t40 selon la posture, 288/288 à t600, aucune perte.
- **Mesuré** (sonde temporaire sur la carte livrée, 300 ticks, 6 troupeaux) :
  93 pas (12 à 19 par troupeau), distance max à l'aire toujours 2 ; un camp
  posé au nord de l'aire a le troupeau hors de portée 10 à 120 ticks sur 300
  selon l'aire (3 à 40 %). Le camp reste fixe : le troupeau peut sortir de sa
  portée, puis y revenir.

## 7. Ce qui n'est pas fait

Lots 2–4 : cueillette qui s'étend, montagne (bois + pierre sur la même aire),
entité de monde générale. Un camp ne poursuit pas un troupeau qui sort de sa
portée : il attend son retour (l'aire est le point fixe). Le joueur ne chasse
qu'à l'âge 1, et pas sur le plateau D2.

## 8. Inspection visuelle (2026-12-15)

Navigateur sans tête (Chromium), `/?view=full` (cockpit) et `/` (vue joueur), carte
livrée du village, simulation en pause. Captures regardées : carte, survol,
aperçu, pose et inspecteur.

**Vérifié à l'écran**
- **Marqueurs** : sphères **ambre** pour le gibier, distinctes des baies rouges
  de la cueillette. Au battement de t10 (capture t9 puis t14), 4 troupeaux sur 6
  changent de case (`13,6 → 13,7`, `19,15 → 18,15`, `3,6 → 3,7`, `6,17 → 7,17`),
  2 restent à leur aire ; les marqueurs suivent le déplacement. Aucune erreur
  console.
- **Survol d'une case de gibier** : « Gibier · 800/800 · repousse (seuil 200) ».
- **Carte du camp de chasseurs** : « 2 bois + 1 pierre » ; son texte : « 12
  nourriture/tick depuis le gibier à portée · plus qu'une hutte par main ; le
  gibier repousse s'il en reste 25 % et se déplace dans un rayon de 2 cases ».
- **Sélection du camp** : cases de portée surlignées autour du curseur ; survol
  « Camp de chasseurs · 2 bois + 1 pierre — pas assez de pierre · 1 gibier à
  portée · 800 nourriture ».
- **Inspecteur d'un camp posé** (cockpit et vue joueur) : « 1 gibier à portée ·
  800 nourriture », « affectation · en construction », boutons « Mettre au
  repos » / « Retirer ».

**Observé, préexistant et hors du lot (non corrigé ici)**
- L'inspecteur d'un bâtiment affiche ses mots techniques : « building-1 —
  huntingCamp · underConstruction » et « building-1 : huntingCamp ·
  underConstruction » (libellé `buildingLabel`, tel quel depuis avant Step191).
- Un survol long près du bord droit dépasse la largeur de la fenêtre (texte
  tronqué à 1280 px).

**Non regardé à l'écran** : les survols « ne repousse plus (seuil 200) » et
« disparu » après épuisement d'un troupeau, et l'inspecteur d'un camp terminé et
staffé (couverts par les tests unitaires).

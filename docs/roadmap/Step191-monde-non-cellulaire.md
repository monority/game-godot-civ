# Step191 — la ressource n'est plus la cellule (note de conception, 2026-12-15)

> **Statut : PLANNED — la note est écrite, rien dans `src/` n'a bougé.**
> Aucune règle n'est changée par ce document.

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

## 6. Ce qui n'est pas fait

Aucun code, aucune règle, aucun test, aucun réglage. Ce document ne fait que
garder la demande pour la suite.

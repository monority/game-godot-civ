# Step190 — le gibier se reproduit s'il en reste (2026-12-15)

> **Rôle.** La fiche du lot : ce qui était déjà vrai, ce qui change, ce qui est
> mesuré, ce qui reste pour plus tard.

## 1. La demande, citée

- 2026-12-15 : « la cueillette est censée se régénérer comme les animaux ; mais
  par exemple sur les animaux il faut en laisser pour qu'il se reproduise —
  plus tard on débloque élevage et ferme pour la nourriture à grande échelle. »

## 2. Ce que la loi faisait déjà (lu, pas supposé)

| Question | Réponse mesurée | Où |
|---|---|---|
| La cueillette repousse ? | **oui** : 1 unité par cellule tous les 2 ticks (4 en hiver, saison maigre), jusqu'à sa capacité | `domain/production/gathering.ts` (`regrowFoodGrounds`) |
| Le gibier repoussait ? | **non** : toute cellule `game` était sautée (Step183) | même fonction |
| Pourquoi la cueillette s'épuise sur un âge 1 tenu ? | la bande mange 8 à 12/tick contre 0,5/tick de repousse par cellule : c'est le rythme qui diffère, pas l'absence de repousse | banc `ai-age1 --hold-age1` |

## 3. La loi neuve

- **`GAME_REPRODUCTION_MIN_SHARE = 0,25`** (`content/gathering.ts`) : un
  troupeau ne se reproduit que s'il en reste **au moins un quart** de la cellule
  (`ceil(capacité × 0,25)` ; **200** sur les cellules de 800 de la carte).
- Au seuil ou au-dessus : le gibier repousse **au même rythme que la cueillette**
  (1 unité par cellule tous les 2 ticks, 4 en hiver), jusqu'à la capacité.
- Sous le seuil : le troupeau est vidé, **il ne revient pas** — c'est la
  différence avec les buissons, qui repoussent toujours.
- Le seuil est une part et non un nombre fixe : une cellule plus petite ou plus
  grande garde la même règle.

## 4. Interface

- Texte du camp de chasseurs : « … plus qu'une hutte par main ; le gibier
  repousse s'il en reste 25 % » (pourcentage lu sur la constante).
- Survol d'un terrain de gibier : `repousse (seuil 200)` au-dessus du seuil,
  `ne repousse plus (seuil 200)` en dessous, `disparu` à zéro (seuil lu sur la
  capacité de la cellule). La cueillette dit toujours `repousse`.
- Aucune sauvegarde neuve : la nature et la capacité existaient déjà.

## 5. Tests re-ciblés avec leur cause

- `tests/hunting.test.ts` : le cas « keeps the game gone » devient la
  reproduction au seuil — vidé → reste à 0 ; 199 → ne repousse pas ; 200 → +1
  par battement ; s'arrête à la capacité ; la cueillette repousse dans tous les
  cas.
- `tests/building-copy.test.ts` : n'attend plus « ne revient pas » mais
  « repousse » et « 25 % » (lu sur la constante).

## 6. Vérification

`npx tsc --noEmit` 0 · `npx eslint .` 0 · `npx vitest run` **498 passés /
10 sautés** · `pnpm run test:scenarios` **9/9** aux mêmes dates · `pnpm run
test:audit` **0 trouvaille** (79 fichiers / 530 déclarations) · `pnpm run
test:benches` **5 verts** · `pnpm run build` **171,84 kB**. Lignes de référence
inchangées : le joueur de référence ne pose pas de camp de chasseurs.

## 7. Ce qui reste pour plus tard

- **L'élevage** (animaux domestiques, nourriture à grande échelle) n'est pas
  commencé : aucune règle, aucun bâtiment.
- La **ferme** existe déjà à l'âge 2 (12 nourriture/tick, sol qui ne s'épuise
  jamais) : c'est le grand rendement de la nourriture aujourd'hui.
- Le rendu à l'écran des nouveaux survols n'a pas été regardé.

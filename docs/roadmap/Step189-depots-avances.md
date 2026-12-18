# Step189 — le grand dépôt, le stockage de l'âge 2 (2026-12-15)

> **Rôle.** La fiche du lot. Elle dit ce qui est mesuré, ce qui est livré et ce
> qui reste ouvert. Les chiffres marqués **mesuré** sortent des commandes citées
> en §5.

## 1. La demande, citée

- 2026-12-14 : « Des dépôts plus avancés pourront se débloquer plus tard. »
- 2026-12-15 : le propriétaire choisit **« Dépôts avancés »** : un dépôt plus
  cher, débloqué plus tard, qui monte le plafond des matériaux.

## 2. Ce que le jeu sait déjà (lu, pas supposé)

| Question | Réponse mesurée | Où |
|---|---|---|
| Plafond des matériaux | **150** de base + **150** par dépôt opérationnel, un seul chiffre pour bois, pierre et planches | `domain/storage/storage.ts` (`materialCapacity`) |
| Un dépôt en chantier ou au repos | ne compte pas | `countActiveOfType` |
| Le petit dépôt | âge 1, **5 bois**, ne produit rien, n'emploie personne | `content/depots.ts` (`depot`) |
| Ce que la ligne de référence atteint | bois max **291**, pierre **240**, planches **254** sur 1 500 ticks (`after-door --houses 32`) : le plafond de 300 n'est presque jamais touché | sonde `after-door` |

## 3. Ce qui est livré

- **`largeDepot` — « Grand dépôt »** (`content/depots.ts`, avec le petit dépôt :
  `buildings.ts` était à 300 lignes exactement).
  - **Âge 2** et **Maçonnerie** requise, comme l'entrepôt : du bois scié et de
    la pierre taillée, pas un tas de rondins.
  - **4 planches + 8 pierres**, prix payé à la pose (D3 inchangée).
  - **+450 de plafond** = trois dépôts en un seul bâtiment
    (`MATERIAL_PER_LARGE_DEPOT`), pour ne plus multiplier les cases et les
    chantiers quand le stock déborde.
  - Ne produit rien, n'emploie personne. 2 ticks de chantier (+1 tick de
    portage, comme tout bâtiment depuis Step188 étape 5).
- **La loi** : `materialCapacity` = base + dépôts × `materialPerDepot` + grands
  dépôts × `materialPerLargeDepot`. Le nouveau nombre vit dans
  `state.rules.storage` (une difficulté peut le déplacer), composé par
  `standard` dans `content/difficulties.ts`. Rien de nouveau dans la sauvegarde :
  le plafond est dérivé de l'état des bâtiments.
- **Interface** : carte de palette dans la section industrie, juste après le
  dépôt ; texte d'inspection qui lit `MATERIAL_PER_LARGE_DEPOT` et
  `BASE_MATERIAL_CAPACITY` ; glyphe CSS (magasin à toit) ; forme 3D à socle et
  toit à deux pans, distincte du petit tas de rondins ; refus `ageLocked` avant
  l'âge 2 puis `techLocked` avant Maçonnerie.
- **Joueur de référence** (`tests/selfplay.governor.ts`,
  `materialStorageActions`) : quand un matériau est épinglé, à l'âge 2 il pose
  le grand dépôt **avant** le petit ; le petit reste le repli si les planches
  ou la pierre manquent. Les deux passent avant l'entrepôt.

## 4. Mesures

| Question | Réponse mesurée |
|---|---|
| Plafond sans dépôt | **150** |
| Après un petit dépôt opérationnel | **300** (150 + 150) |
| Après un grand dépôt opérationnel | **750** (150 + 150 + 450) |
| Après deux grands dépôts | **1 200** (150 + 150 + 2 × 450) |
| Un grand dépôt en chantier | ne compte pas (plafond inchangé) |
| Un grand dépôt mis au repos | plafond **150** (comme le petit) |
| Avant l'âge 2 | refus `ageLocked` |
| Avant Maçonnerie (âge 2) | refus `techLocked` |
| Prix payé à la pose | planches et pierre à zéro après le placement |

**Sonde du joueur de référence** (carte vide, bois épinglé injecté au tick 121,
âge 2, Maçonnerie acquise, planches 10, pierre 296) : le grand dépôt est posé au
**tick 169** ; en fin de fenêtre (t400), **2 grands dépôts** opérationnels et
1 petit, plafond **1 200**.

**Lignes de référence : inchangées.** `after-door --houses 32` : âge 1 t1→t120
(porte t120), âge 2 t121→t213 (porte t126), âge 3 t214→t1500, 192 bouches,
102 bâtiments, stocks max identiques (bois 291, pierre 240, planches 254).
Banc `ai-age1` : porte **t47**, 24 bouches. Les gardes de posture
Step107/108/113/114/115/085 ne bougent pas : le plafond n'est jamais épinglé
sur ces lignes, donc le grand dépôt n'y est jamais posé.

## 5. Vérification

`npx tsc --noEmit` 0 · `npx eslint .` 0 · `npx vitest run` **498 passés /
10 sautés** (+1 garde : refus, prix, +450, perte au repos) · `pnpm run
test:scenarios` **9/9** aux mêmes dates · `pnpm run test:audit` **0 trouvaille**
(79 fichiers / 530 déclarations) · `pnpm run test:benches` **5 verts** ·
`pnpm run build` **171,58 kB** · `pnpm run test:e2e` **24/24** (ordre de palette
re-pinné avec `largeDepot`).

## 6. Limites dites

- Le grand dépôt ne sert que quand le plafond de 300 est atteint : sur la ligne
  de référence actuelle (`after-door --houses 32`), ce n'est jamais le cas, donc
  le joueur de référence ne le pose pas dans cette partie.
- Le rendu à l'écran du nouveau glyphe et de la nouvelle forme 3D n'a pas été
  regardé.
- Aucun dépôt plus avancé (âge 3, ou palier suivant) n'est ouvert.

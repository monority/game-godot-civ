# Step183 — Les chasseurs, et la rotation des cultures à l'âge 2

Décisions du propriétaire, citées :

- « Ok chasseurs (plus tard on ajoutera les habitants qui se baladent, mais je
  pense que c'est trop tôt pour l'instant ? (on verrait les habitants aller
  cueillir / récolter / transporter etc.) » — les habitants animés sont
  **reportés**, pas planifiés ici.
- « Crop rotation est pour moi age 2 ».

---

## 1. Ce que le lot livre

| Question | Réponse livrée | Où |
|---|---|---|
| Un deuxième poste de nourriture à l'âge 1 | **Camp de chasseurs** (`huntingCamp`), 12 nourriture/tick pour une main | `src/content/buildings.ts` |
| Sur quoi il travaille | Le **gibier** (`kind: "game"`), une nature de terrain dans la même table que la cueillette | `src/content/gathering.ts`, `src/domain/world/deposits.ts` |
| Ce que le gibier a de particulier | Il **ne repousse pas** : 800 par cellule, six cellules sur la carte livrée | `src/content/world.ts`, `regrowFoodGrounds` |
| Son prix | 2 bois + 1 pierre (une pointe taillée, comme la hache du bûcheron) | `src/content/buildings.ts` |
| La techno de la ferme | `cropRotation` passe à l'**âge 2** | `src/content/techs.ts` |

### 1.1 Pourquoi 12 par main, et pourquoi le gibier ne revient pas

Le camp de chasseurs n'est pas une meilleure hutte : c'est le **coup de
collier** de l'âge 1.

- 12/tick, exactement le rendement d'une ferme, contre 8 pour la hutte : la
  chasse est le seul poste de l'âge 1 qui ne se paie pas en patience.
- Le gibier ne repousse jamais : un camp vide sa réserve en une centaine de
  ticks, puis le troupeau est parti. La ferme (âge 2) reste donc le seul poste
  qui ne s'épuise pas — la chasse rapproche la porte des 20 bouches, elle ne
  remplace pas l'agriculture.
- Il se paie en pierre, ce qui donne à la carrière un deuxième client à l'âge 1
  et empêche le camp d'être un achat réflexe à côté d'une hutte à 2 bois.

### 1.2 La nature d'un terrain, et pas une deuxième table

`foodDeposits` porte désormais deux natures (`forage`, `game`) dans la même
table, avec `kind` **optionnel** : absent = cueillette, c'est-à-dire exactement
ce qu'était tout terrain avant ce lot. Conséquences :

- **aucune migration** : une sauvegarde antérieure se recharge à l'identique
  (`SAVE_VERSION` inchangé), et `expectDeposits` / `expectDepositSeeds`
  conservent le champ quand il existe ;
- un seul dessin de carte, un seul canal de gisements, une seule phase de
  récolte ;
- la loi est dans `src/domain/production/foodGrounds.ts` : `foodPostProfile`
  dit quel sol un poste travaille, à quelle portée et à quel rendement. La
  hutte et le chasseur partagent la géométrie (portée 2, poids 0,75 à deux
  cases) et ne partagent pas le sol.

## 2. Mesures

### 2.1 Le banc de l'âge 1 ne bouge pas

`node tools/testing/ai-age1.mjs --ticks 120` (carte vide) :

- **porte t53**, 20 habitants, 24 lits, satisfaction min **78 %** ;
- 10 postes staffés, bois 47 à la porte, 50/53 ticks à deux types abordables.

Identique au tick près à Step182 : le joueur de référence n'achète pas encore
de chasseur (voir §4).

### 2.2 Ce que la techno déplacée coûte à la ligne de référence

`cropRotation` n'agit que sur les fermes, qui n'existent qu'à l'âge 2 : la
vendre à l'âge 1 était vendre une amélioration d'un bâtiment impossible à
poser. La déplacer coûte au joueur de référence le `+1` par ferme plus tard.
Pins re-datés **avec leur cause**, jamais relâchés :

| Garde | Avant | Après | Cause |
|---|---|---|---|
| Step084, bouches servies | 340 | **335** | le `+1` par ferme arrive à l'âge 2 |
| Step107, eau du réveil / du livré | 4.22 / 1.09 | **4.125 / 1.633** | même cause |
| Step085, bandes | 824 / 33 / 162 | **834 / 32 / 148** | même cause |
| Step085, dernières bandes | 1 500 / 1 370 / 1 476 | **1 500 / 1 432 / 1 482** | même cause |
| Step113, enseigné = livré | 0.620 = 0.620 | **0.62 < 0.63** | l'enseignement paie ses fermes plus tôt, donc perd un peu plus |
| Step114, `base` lecture = écrit | 0.620 = 0.620 | **0.593 < 0.620** | même cause |
| Step114, `far` lecture < écrit | 0.620 < 0.620 | **égalité 0.620** | le plateau n'a plus de trou à combler |
| Parc avant camp, parcs | 53 / 54 | **54 / 55** | même cause |
| Parc avant camp, caisse | 721 | **768** | même cause |

### 2.3 Ce que la techno déplacée laisse ouvert

L'âge 1 ne propose plus **qu'une** techno (Maçonnerie) alors que sa porte en
demande une : le jalon reste vrai et payable, mais il n'est plus un choix. Les
trois journées rejouées (`balanced`, `age2`, `age3`) achètent donc Maçonnerie à
l'âge 1 et retrouvent **exactement** leurs chiffres (t=50 / t=107 / t=187,
argent 3 171 / 7 179) : même prix (10 bois), et l'effet de la rotation ne
comptait pas dans ces fenêtres.

## 3. Écran

- **Silhouette** : tente de peaux et ramures (`renderer/shapes.ts`), à côté de
  la hutte (cône + panier) sans la confondre avec elle.
- **Glyphe** : crâne à ramures (`nova.css`), liseré « survie ».
- **Carte de palette** : septième carte de « Habitat & survie », juste après la
  hutte. Le gibier se dessine en ambre sur la carte, la cueillette en rouge.
- **Aperçu au curseur et inspecteur** : un chasseur compte ses **troupeaux**
  (« 2 gibiers à portée · 1 600 nourriture »), une hutte ses terrains ; le
  survol d'une cellule de gibier dit « ne revient pas ».
- **Ligne de saison** : les camps qui rapportent s'ajoutent aux huttes et aux
  fermes (`workingHuntingCamps`).

### 3.1 La palette a dû être remesurée

Sept cartes dans la première section ne tenaient plus dans les 900 px de la
palette à 1280 × 720 : à 132 px de large il n'en tient que six, la septième
passait à la ligne et la palette recouvrait la rangée des calques de **47 px**
(mesuré). Réglages mesurés, sans toucher aux noms ni aux outillages :

- largeur minimale de carte **132 → 124 px** : sept colonnes tiennent dans les
  900 px (7 × 124 + 6 × 5 = 898) ;
- écart vertical de la grille à **3 px** et rembourrage des cartes à **3 px**,
  parce que les noms passent à deux lignes à cette largeur.

Résultat mesuré à 1280 × 720 : palette bas à **665** pour des calques à **666**,
noms entiers, aucune carte rognée, colonne d'outils **inchangée** (316 px,
bouton `pause` cliquable). Une première tentative avait rétréci la colonne
d'outils à 260 px : la rangée de vitesse y passait sur deux lignes et le bouton
`pause` finissait **sous** la rangée des calques — cinq e2e l'ont dit, la
mesure a tranché, et le réglage a été annulé. L'e2e `smoke` garde l'invariant.

## 4. Ce que ce lot ne fait pas

- **Le joueur de référence n'achète pas de chasseur.** La loi est mesurée par
  `tests/hunting.test.ts` (12/tick, gibier seul, pas de repousse, sauvegarde),
  pas par une ligne jouée : apprendre au gouverneur à chasser est un sujet à
  part, avec ses propres pins.
- **Les habitants qui se déplacent** (cueillir, récolter, transporter) sont
  reportés : trop tôt tant que la boucle économique bouge encore.
- La porte de l'âge 1 reste à **t53** ; le chasseur ne la raccourcit pas parce
  que personne ne l'utilise encore.

## 5. Vérification

| Contrôle | Résultat |
|---|---|
| `npx tsc --noEmit` | 0 |
| `npx eslint .` | 0 |
| `npx vitest run` | **485 passés / 10 sautés** (495) |
| `pnpm run test:audit` | **0 trouvaille** (78 fichiers / 516 déclarations) |
| `pnpm run test:scenarios` | **9/9** (t=50 / t=107 / t=187) |
| `pnpm run test:benches` | **5 verts** |
| `pnpm run build` | OK (167,93 kB) |
| e2e | **23/23** (1,6 min) |

Deux défauts d'écran ont été trouvés par ces contrôles, pas par l'œil : la
palette recouvrait les calques de 47 px (septième carte), et une première
réparation par la colonne d'outils cassait le bouton `pause` (rangée de vitesse
sur deux lignes, bouton sous les calques) — cinq e2e l'ont dit, le réglage a été
annulé et remplacé par la largeur de carte.

# Step181 — L'âge 1 se nourrit sans ferme, et le camp se taille en pierre (2026-12-11)

**Statut : LIVRÉ le 2026-12-11 (Step182) — voir §8 pour les chiffres
mesurés.** Les chiffres marqués **fait** sont lus dans le code ou mesurés le
2026-12-11 ; ceux marqués **dérivé** sont de l'arithmétique sur ces faits. Le
parc a déjà été livré (âge 2, commit `2a79786`) : ce plan ne le rouvre pas.

---

## 0. La demande

> « Ce serait bien que la ferme et le parc ne soient pas encore disponibles,
> parce que ça n'a pas de sens. La ferme sera débloquée plus tard. Le camp de
> bûcherons, on peut peut-être le faire avec de la pierre, comme ça c'est
> logique. Qu'est-ce que tu en penses ? »

Trois demandes, dont une déjà faite (le parc). Ce document traite les deux
autres **dans l'ordre où elles peuvent tenir** : la ferme d'abord (§3), parce
que son verrou dépend d'un travail qui n'existe pas encore ; le camp ensuite
(§4), parce qu'il est indépendant mais qu'il coûte du rythme.

---

## 1. Ce que la mesure dit déjà (fait, 2026-12-11)

| essai | résultat mesuré | lecture |
| --- | --- | --- |
| **parc verrouillé à l'âge 2** | âge 1 identique : porte **t41**, 28 habitants, 39/41 ticks à deux types abordables ; gardes de la ligne **32/32** | livré, sans coût |
| **ferme verrouillée à l'âge 2** | nourriture **0 sur 60 ticks**, population plafonnée à **8**, **porte jamais ouverte**, 2 postes staffés à t60 | l'âge 1 ne survit pas à ce verrou aujourd'hui |
| **camp à 1 pierre** | porte **t41 → t60** (+46 %), 20 habitants à la porte, bois **0** à la porte (nourriture 332, eau 76) | jouable, mais l'âge 1 perd la moitié de son rythme |
| **camp à 1 pierre, 120 ticks** | la porte reste à **t60** : le retard n'est pas un artefact de fenêtre | le prix est structurel, pas un à-coup |

Le parc était le cas facile : l'air n'apparaît qu'à l'âge 2 et le confort à
l'âge 3, l'âge 1 n'en posait aucun. La ferme est le cas difficile, et la
mesure dit pourquoi (§2).

---

## 2. Le vrai blocage de la ferme : le joueur de référence ne connaît pas la hutte

### 2.1 La loi du jeu permet pourtant l'âge 1 sans ferme

| fait | valeur | où |
| --- | --- | --- |
| Rendement d'une hutte de cueillette | **8 nourriture/tick** | `domain/production/gathering.ts` `FOOD_PER_GATHERING_HUT_PER_TICK` |
| Rendement d'une ferme | **12/tick** | `domain/production/production.ts` `FOOD_PER_FARM_PER_TICK` |
| Portée d'une hutte | **2 cases** (12 cases de terrain), adjacentes mieux payées | `FOOD_HUT_REACH` |
| Terrains de cueillette sur la carte livrée | **16 × 2 000**, repousse de la carte | `content/world.ts` `SHIPPED_FOOD_DEPOSITS` |
| Consommation | **1 nourriture par bouche et par tick** | `domain/population/population.ts` |
| Admission | `récolte ≥ population + 1` | `updatePopulation`, Step166 |

**Dérivé** : la porte de l'âge 1 demande 20 bouches → 20 nourritures/tick →
**3 huttes staffées (24)** suffisent, soit 6 bois et trois mains. 2 000 de
terrain à 8/tick = 250 ticks de cueillette par hutte : le grenier n'est pas
la contrainte. Le jeu, tel qu'il est livré, **peut** ouvrir l'âge 1 sans une
seule ferme.

### 2.2 Ce qui manque n'est pas une règle, c'est une politique

`grep gatheringHut tests/selfplay.*` → **zéro occurrence**. Le joueur de
référence (gouverneur des bancs, qui produit tous les pins de `selfplay`,
`ai-age1`, `measure-*`) ne construit **jamais** de hutte : son groupe
`farm` (`selfplay.growth.ts`, `farmGroup`) dimensionne des fermes sur la loi
(`farmsNeeded`, `reserve.farms`, `farmsForAgeFoodGoal`) et rien d'autre. Le
kit du village en pose au départ, elles restent sans main, et l'âge 1 meurt
de faim dès que la ferme est interdite. C'est exactement ce que la mesure du
§1 montre : 2 postes staffés, nourriture 0.

**Conséquence de plan** : verrouiller la ferme sans toucher au gouverneur
mesure le gouverneur, pas le jeu. Le verrou doit venir APRÈS une doctrine de
cueillette, sinon on inscrit une faim dans le contenu pour cacher un trou
dans le harnais.

---

## 3. Lot A — l'âge 1 se nourrit de cueillette (puis la ferme passe à l'âge 2)

### A1. Doctrine de cueillette du joueur de référence

- `farmGroup` devient `foodGroup` : tant que la loi dit « cueillette » (âge 1),
  il vise `ceil((population + 1) / 8)` huttes staffables, posées **à portée
  d'un terrain** (`foodDepositNear`, la même lecture que `buildingStoneCost`
  évite : une seule source de vérité).
- À partir de l'âge 2, le groupe retrouve la doctrine ferme actuelle, sans
  changement de nombre (`farmsNeeded`, `reserve.farms`).
- Le mot `farm` reste le nom du groupe dans `buildOrderFor` : la posture
  Step108/Step114/Step115 s'appuie sur ces noms, on ne renomme pas une
  posture dans un lot de contenu.

**Porte A1** : ferme encore autorisée → les gardes de posture ne doivent pas
bouger d'un chiffre. Si un pin bouge, la doctrine a changé la ligne et il faut
le mesurer avant de continuer.

### A2. Le verrou de la ferme

- `BUILDING_DEFINITIONS.farm.requiredAge = 2`, avec le commentaire qui dit
  pourquoi (l'agriculture est une découverte de l'âge 2 ; la hutte est l'âge 1).
- La palette affiche déjà l'âge des bâtiments verrouillés (atelier) : rien à
  écrire, à vérifier.

**Porte A2 (chiffrée, avant tout pin)** :
- la porte de l'âge 1 s'ouvre **≤ t50** (aujourd'hui t41 ; +9 ticks de tolérance
  pour trois huttes au lieu de deux fermes) ;
- la nourriture n'est **jamais à 0** après t10 ;
- 20 bouches atteintes avec **au moins 3 huttes staffées** ;
- satisfaction min ≥ 70 % pendant la fenêtre (le jalon l'exige).

Si la porte dépasse t50 : ne pas relâcher la porte, revenir à A1 (une hutte
de plus, ou un terrain plus proche du Centre) et re-mesurer.

### A3. Les pins qui vont bouger (inventaire, pas promesse)

- `tests/selfplay.*`, `tools/testing/ai-age1.ts` (mesure), `tools/agent/
  scenarios/*` (journey-age1 si présent), `tests/park-before-camp`,
  `tests/measure-*` : tout ce qui construit une ferme en âge 1.
- Les tests unitaires qui posent une ferme sur un état d'âge 1 (une dizaine de
  fichiers, cf. `grep "type: \"farm\""`). Eux se datent par la **règle**
  (« la ferme est un bâtiment d'âge 2 »), comme `regrowth.test.ts` l'a fait
  pour le parc : le fixture se place dans l'âge qui autorise le bâtiment, il ne
  relâche aucune assertion.
- `tests/building-copy.test.ts` : la ligne de la ferme doit continuer à lire la
  loi (aucun chiffre recopié).
- Aucune sauvegarde à migrer : `requiredAge` est du contenu, pas un champ de
  partie.

### A4. La conséquence de design à trancher (D2, §6)

L'âge 1 n'offre que deux technos à 10 bois, et l'une (`cropRotation`, +1
nourriture par ferme) **n'a plus d'effet à l'âge 1** : la porte demanderait
d'acheter une techno inerte pour partir. Soit c'est accepté (on paie pour
l'âge 2), soit la porte de l'âge 1 change de dimension. Aucune des deux ne se
décide dans ce lot.

---

## 4. Lot B — le camp de bûcherons se paie en pierre

### B1. Le prix

- `lumberCamp.stoneCost = 1`, `woodCost` reste 0. Une hache de pierre : le
  premier geste devient « tailler la pierre », pas « attendre du bois ».
- La carrière reste à 8 bois (c'est elle qui ouvre la chaîne, et elle ne peut
  pas se payer en pierre : ce serait le verrou du seul producteur de pierre).

### B2. Le départ à trancher (D1, §6) — trois options mesurées

| option | effet mesuré | coût |
| --- | --- | --- |
| **O1 — semer 2 pierres dans le kit** | le premier camp se pose t1 ; la porte reste à mesurer (attendu ≈ t41-t45) | adoucit « on part de rien » (Step169) |
| **O2 — carrière à 4 bois** | raccourcit la chaîne de 4 ticks de récolte ; porte à re-mesurer | la carrière devient très bon marché (8 → 4) |
| **O3 — accepter t60** | mesuré : porte t60, bois 0 à la porte | l'âge 1 double presque ; le bois à 0 à l'entrée de l'âge 2 est une fragilité |
| O4 — pierre seulement à l'âge 2 (`STONE_FROM_AGE_2`) | le camp redevient gratuit à l'âge 1 (situation actuelle) | contredit la demande |

**Recommandation** : O1 (2 pierres semées), parce que la pierre reste le prix
du camp toute la partie et que le kit ne fournit que le premier pas — c'est la
même logique que la clairière de 60 bois déjà semée par le Centre (Step169).
O3 est le repli si le propriétaire préfère une ouverture plus lente.

### B3. Porte B

- porte de l'âge 1 **≤ t50** et bois **> 0** à la porte (avec O1) ;
- le camp se pose **t1-t2** (premier geste jouable) ;
- âge 2 : la carrière, le camp et le puits gardent leurs prix (aucune boucle
  pierre → pierre) ;
- `docs/game/` : la ligne du camp et la ligne de la ferme disent leur âge.

---

## 5. Ordre de travail et protocole

1. **A1** doctrine hutte, ferme autorisée → `tsc`, `eslint`, unit, selfplay,
   `ai-age1` : **zéro pin déplacé** (sinon mesurer la cause avant d'avancer).
2. **A2** verrou ferme → portes A2 ; puis re-dater les pins avec leur cause
   dans le commentaire (jamais affaiblir : une garde relationnelle qui tombe à
   l'égalité se documente, elle ne se réécrit pas en `≤`).
3. **B1+B2** pierre du camp + option D1 → porte B ; mesurer `ai-age1` avant et
   après, pas seulement après.
4. **Docs** : `07-PROGRESSION.md` (table des bâtiments si elle existe),
   `STATE.md` (une ligne, chiffres réels), `SAVE-FORMAT.md` **inchangé**.
5. Pipeline complet : `tsc`, `eslint`, unit, structure, audit, scénarios,
   bancs, build, e2e. Le lot ne se commite qu'avec la porte chiffrée tenue.

### Réversibilité

Chaque lot est indépendant : A2 sans A1 est interdit (il mesure un trou du
harnais), B sans A est possible. Si la porte A2 dépasse t50 deux fois de
suite, on s'arrête et on rapporte la mesure au propriétaire plutôt que de
desserrer la porte.

---

## 6. Décisions qui appartiennent au propriétaire

| id | question | recommandation |
| --- | --- | --- |
| **D1** | Comment le premier camp se paie-t-il en pierre ? | **O1** : 2 pierres au kit, le reste à la carrière |
| **D2** | L'âge 1 garde-t-il `cropRotation` comme techno de porte alors qu'elle n'agit qu'à l'âge 2 ? | la garder (on achète pour la suite), et le dire dans le panneau |
| **D3** | La hutte reste-t-elle à 8/tick (elle nourrit 8 bouches pour une main, contre 12 pour la ferme) ? | oui : la ferme garde +50 % et un sol qui ne s'épuise pas |
| **D4** | La porte de l'âge 1 doit-elle rester courte (t41-t50) après ces deux lots ? | oui, c'est la contrainte de rythme du plan |

---

## 7. Ce que ce plan ne fait pas

- Il ne touche pas au parc (livré).
- Il ne change pas le prix de la ferme à l'âge 2 (planches), ni son rendement.
- Il n'ajoute aucune ressource, aucune migration de sauvegarde.
- Il ne promet pas que la porte reste exactement à t41 : la cible est ≤ t50,
  mesurée, pas espérée.

---

## 8. Livré le 2026-12-11 (Step182) — ce que la mesure a dit

**Décisions du propriétaire** : le camp coûte **2 pierre**, la carrière reste
en bois, la ferme est une découverte de l'âge 2, et l'âge 1 mange de la
cueillette (deux huttes d'abord, les chasseurs plus tard). D1 est donc tranché
**sans** semer de pierre (O3 de la §4) : la chaîne `bois → carrière → pierre →
camp` est le premier geste de l'âge. D2 : `cropRotation` reste la techno de la
porte — elle se paie pour l'âge 2.

| fait mesuré | valeur | lecture |
| --- | --- | --- |
| porte de l'âge 1 | **t53** (t41 avant) | les douze ticks sont la carrière et la pierre, pas les huttes |
| population à la porte | **20** | 3 huttes construites, 2 staffées à cet instant (9 postes staffés) |
| famine | jamais 0 après t5 | les 5 ticks à zéro sont le départ à 0/0/0 |
| satisfaction minimale | **78 %** (t11) | au-dessus du palier `correct` (70) |
| plateau D2 | âge 2 à **t30**, pop **120** à t2400 | la référence complète tient |
| la ligne sans le hissage | porte **t55** | le filet du Centre part en hutte et en puits |
| la ligne sans le garde-fou de recherche | **figée à 40 bouches** | 10 des 12 bois en techno au tick 2, carrière jamais payable |

**Deux huttes ne suffisent pas à 20 bouches** : elles rendent 16/tick et
l'admission exige `récolte ≥ population + 1`. Le jalon « deux huttes » est le
premier de l'âge ; la troisième est ce que la porte des 20 demande. C'est écrit
ici parce que le chiffre du propriétaire (20) et la loi (16) ne disent pas la
même chose, et c'est la loi qui décide.

**La terre repousse — et c'était la bande qui ne le lisait pas** (propriétaire,
2026-12-11 : « les cueillettes se régénèrent au fil du temps. Logiquement. »).
Le premier diagnostic de ce pas était faux : `regrowFoodGrounds` rend une unité
par coin tous les deux ticks (quatre en hiver), et à t150 la carte portait
encore **30 000 unités sur 16 coins**. La faute était dans le joueur de banc :
`standDownHuts` couchait une hutte dès qu'un camp restait inactif — sans
vérifier qu'une main manquait, et sans jamais la relever. Résultat mesuré :
40 bouches, 2 huttes debout, nourriture 0, la moitié de la carte encore pleine.
La bande ne couche plus, à l'âge 1, que pour un poste que l'affectation a
vraiment refusé faute de bras (`rejected === "no-workers"`), et elle **relève**
une hutte quand la récolte ne couvre plus les bouches et que son coin peut
payer une vacation. Après la correction : âge 1 tenu 300 ticks → 8 huttes
debout et staffées, nourriture 100 → 387, la terre qui descend de 31 805 à
17 823 unités (la fin de la cueillette reste la vraie horloge de l'âge), et la
ligne livrée à **120 bouches** au t200 au lieu de 63. Un réveil symétrique
guidé par les seules mains libres a été essayé et écarté : il vole les bras des
puits et refait tomber la ligne à 63 bouches.

**Conséquence de posture à connaître** : la chaîne de pierre est la même pour
toutes les postures, donc la première moitié de la partie ne les départage plus
— `taught` = `shipped` (0.620), la lecture fait jeu égal sur `base` et cède ses
deux variantes (0.573 contre 0.620), la moyenne passe à 0.595 contre 0.620. Ce
sont des gardes re-datées avec leur cause, pas des gardes relâchées : si la
chaîne cesse d'être le goulot commun, ces trois lignes le diront.

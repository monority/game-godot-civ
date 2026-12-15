# Step188 — des mains qui ne sont jamais perdues, et des dépôts

> **Rôle.** Le plan du lot. Il dit ce qui est mesuré, ce qui est décidé, et ce
> qui attend le propriétaire. Aucune règle ne s'applique tant qu'une étape n'est
> pas livrée et mesurée : la feuille est un plan, pas un état.

## 1. La demande, citée

- 2026-12-14 : « Je pense que constructeur, transporteur, c'est un peu la même
  chose, mais il faut qu'on regarde pour ces deux choses. »
- 2026-12-14 : « On devrait commencer le jeu avec plus de bois sinon on peut
  facilement se bloquer. genre 30. Le bois se pose à côté du centre de colonie.
  Quand on pose le centre de colonie un dépôt se crée à côté. Il faut d'ailleurs
  qu'on puisse poser un dépôt pour les ressources (toutes les ressources). Des
  dépôts plus avancés pourront se débloquer plus tard. »

Modèle visé, celui du propriétaire : **Kingdom Reborn**. Les habitants qui ne
sont pas assignés à un bâtiment de production sont les **constructeurs et les
transporteurs** — les « emplois fillers ».

## 2. Ce que le jeu fait aujourd'hui (lu, pas supposé)

| Question | Réponse mesurée | Où |
|---|---|---|
| Qui travaille ? | les bâtiments de production prennent des mains dans un ordre fixe (ferme → puits → reste) | `domain/jobs/jobs.ts` (`staffingDecision`) |
| Et les mains qui restent ? | **rien** : aucune production, aucun chantier, aucun transport | `staffingDecision` |
| Y a-t-il déjà un emploi filler ? | oui, un seul : les **porteurs de bois** (automne, coffres des maisons), qui ne prennent que des mains libres | `domain/building/heating.ts` (`carrierCount`) |
| Comment se construit un bâtiment ? | les matériaux sont **payés à la pose**, puis 2 ticks de chantier sans personne | `domain/simulation/commands.ts`, `content/buildings.ts` |
| Où vit le bois ? | dans un stock **global** (`state.resources.wood`), jamais sur une case | `domain/resource/resource.ts` |
| Le Centre rend-il du bois ? | oui, **1/tick**, mais seulement sur un gisement **adjacent** | `domain/resource/forest.ts` |

## 3. Décisions prises (propriétaire, 2026-12-14)

1. **Le kit de départ porte 30 bois EN STOCK, et la pose du Centre crée un
   dépôt gratuit à côté** (propriétaire, 2026-12-14 : « quand on place le centre
   de colonie, il faudrait qu'un dépôt se crée juste à côté et qu'il boive
   directement dedans [...] le dépôt est relié à notre inventaire global [...] que
   ça rentre disponible tout de suite, pas que je dois attendre que le bois se
   charge »). Le bois est payable au premier tick, et le dépôt est le meuble
   visible qui le porte. La porte recule à t95 (elle ouvrait à t56 avec 8 bois) :
   c'est le prix assumé de la demande, écrit ici et dans le contrat de session.
2. **Le joueur peut poser un dépôt pour toutes les ressources.** Un bâtiment
   simple à l'âge 1 ; des dépôts plus avancés viendront plus tard.
3. **Constructeur et transporteur sont un seul rôle** : le **manœuvre**.
4. **Le manœuvre reste un pool automatique** (façon A, propriétaire 2026-12-15 :
   « ok je penche pour A ») : les mains sans poste deviennent manœuvres sans
   bâtiment à poser. Pas de centre de constructeurs ; un bâtiment plus avancé
   qui élèverait le plafond du pool reste une piste pour plus tard, pas une
   règle.

## 4. Les étapes, dans l'ordre

### Étape 1 — mesurer les mains libres (aucun code de jeu) — **MESURÉE ET CONTRÔLÉE**

La seule question qui décide si le modèle a de la matière : **combien de mains
dorment à chaque âge ?** Si la colonie occupe tout, les rôles ne servent à rien.
Sonde : `tools/testing/after-door.mjs`, qui relève par tick les bouches, la
capacité des postes staffés et les porteurs, et en tire les mains libres.

Critère d'acceptation : une table `âge → mains libres min / moyenne / max`, sur
la ligne de référence et sur la carte livrée. Rien d'autre.

**Mesuré le 14/12** (`node tools/testing/after-door.mjs --houses 32`, 1 500
ticks, carte vide, joueur de référence) :

| Âge | Mains libres min | moyenne | max | ticks à 0 main libre |
|---|---|---|---|---|
| 1 (t1→t56) | 3 | 7,5 | 18 | 0 / 56 |
| 2 (t57→t144) | 15 | 38,4 | 74 | 0 / 88 |
| 3 (t145→t1500) | 63 | 143,3 | 167 | 0 / 1356 |

Lecture : **le modèle a de la matière, et beaucoup.** Les rôles fillers ne
manqueront pas de bras — c'est l'inverse : à l'âge 3, plus de la moitié de la
colonie ne fait rien (192 bouches, 143 mains libres en moyenne), et aucun tick
de la partie n'a zéro main libre. La première main libre arrive **dès l'âge 1**
(min 3), donc l'étape 4 peut se jouer au tout début, pas seulement à la fin.

Conséquence pour le lot : le pool de manœuvres ne peut pas être « les mains en
trop » sans mesure de débit, sinon il absorbe la moitié de la colonie sans que
rien ne s'y oppose. L'étape 4 devra borner le pool (comme `carrierCount` borne
ses porteurs).

**Contrôle de la mesure (2026-12-14)** — la sonde est vérifiée contre deux
autres sources, sur quatre lignes :

| Ligne | Écart max sonde ↔ drapeaux du tick | Écart max sonde ↔ HUD (porteurs compris) | 1re main libre | Ticks à 0 main libre |
|---|---|---|---|---|
| village, 14 maisons | 0 | 0 | t1 | 0 |
| village, 32 maisons | 0 | 0 | t1 | 0 |
| village, 80 maisons | 0 | 0 | t1 | 0 |
| d2, 14 maisons | 0 | 0 | t1 | 0 |

Les trois lectures sont : la formule de la sonde (`staffingDecision` +
`carrierCount`), les drapeaux `building.staffed` que le tick a réellement
écrits, et `spareWorkers` du HUD (`queries/stats/readers.ts`). Écart **nul sur
6 000 ticks** : la mesure n'invente aucune seconde loi, et la conclusion ne
dépend ni du plafond de maisons ni de l'ouverture.
Tous les postes ont `jobCapacity` 0 ou 1 (`content/buildings.ts`), donc compter
les postes et compter les mains donnent le même nombre — la sonde compte les
mains, ce qui reste juste si une capacité passe à 2.

### Étape 2 — le dépôt de départ à côté du Centre — **LIVRÉE**

Demande du propriétaire, mot pour mot : « quand on place le centre de colonie,
il faudrait qu'un dépôt se crée juste à côté et qu'il boive directement dedans
[...] le dépôt est relié à notre inventaire global [...] que ça rentre disponible
tout de suite, pas que je dois attendre que le bois se charge ».

Ce qui est livré :

- Le bois du kit (`START_KIT.wood`, **30**) est **dans le stock global** dès la
  première seconde : payable au premier tick, rien à ramasser, rien à attendre.
- Poser le Centre pose **un** bâtiment `depot` gratuit et déjà monté
  (`placeStartingDepot`, `domain/simulation/opening.ts`, identifiant fixe
  `depot-starting`) sur la première case orthogonale libre. Il ne s'épuise pas,
  il ne se ramasse pas : c'est le meuble qui porte le stock, et il compte dans la
  capacité de matériaux comme n'importe quel dépôt (150 + 150 = 300).

**Le montant, mesuré le 14/12** (banc de référence, bois en stock + dépôt) :

| Bois au départ | Porte de l'âge 1 |
|---|---|
| 8 (avant la demande) | **t56** |
| 12 | t78 |
| 16 | t84 |
| 20 | t119 |
| **30 (retenu par le propriétaire)** | **t95** |

La cause est la porte elle-même : elle demande 24 bouches **et** 200 de
nourriture, et le bois libre fait bâtir des maisons avant les huttes — plus de
bouches, plus de repas à stocker. Rejoué avec l'ordre « nourriture d'abord » :
t90, donc ce n'est pas l'ordre du joueur de référence qui sauve 30 bois. Le
propriétaire a tranché : **30**, et la promesse du contrat de session est
re-datée à t95, jamais élargie en silence.

Pistes mesurées et écartées : bois semé sur la carte et ramassé 1/tick → t61,
puis t72 si on garde en plus 8 en stock ; Centre à 2 bois/tick → t112.

**Contrôle de l'étape 2 (2026-12-14)** — mesuré sur un état neuf :

| Question | Réponse mesurée |
|---|---|
| Le bois du kit est-il disponible tout de suite ? | oui : **30** en stock à la pose, avant le premier tick |
| Combien de dépôts, à quelle distance ? | **1**, `depot-starting`, sur une case **orthogonale** du Centre |
| Faut-il attendre un chantier ? | non : `operational`, `constructionTicksLeft` **0** |
| Apparaît-il un gisement nouveau ? | non : **8** piles de bois avant, **8** après |
| Que devient la capacité de matériaux ? | **150 → 300** (le dépôt compte) |
| Le dépôt survit-il à une sauvegarde ? | oui : **1** dépôt, capacité **300**, bois **30** après aller-retour |
| La porte de l'âge 1 ? | **t95** avec 30 bois (t56 avec 8 : c'est le prix du kit) |
| Deux Centres, deux dépôts ? | non : le second Centre est refusé (`colonyCenterExists`) |

Ce que le contrôle ne dit PAS : à quoi ressemblent le dépôt et sa position à
l'écran. Aucun œil ne les a vus.

### Étape 2-bis — le kit de 30 tient, et la porte de l'âge 3 est réparée (2026-12-14)

Le propriétaire maintient sa demande : « il faut 30 dès le départ dans le
dépôt ». Le code la sert (`START_KIT.wood = 30`, en stock, plus le dépôt gratuit
à côté du Centre). Restait à faire tenir la partie.

**Ce n'était pas le bois.** Trois leviers mesurés et écartés :

| Levier essayé | Mesure |
|---|---|
| Chauffage 0,25 → 0,15 bûche par lit | **aucun effet** : 2 109 bûches brûlées dans les deux cas, les feux sont bornés par les porteurs |
| Coucher les ateliers quand le tas de planches est plein | planches 2 950 → 1 932, **2 238 bois rendus**, âge 3 toujours absent |
| Compter les postes de nourriture qui produisent | porte **t125** au lieu de t95 : pire |

**La cause réelle, trouvée en lisant la porte.** L'âge 3 exige un parc de
confort par dix lits. Avec 24 maisons, cela fait **15 parcs**. Un parc se pose
sur une case libre collée à une pile de bois : la carte n'en porte pas autant.
Le joueur, dont la règle est « je ne franchis pas une porte que je ne peux pas
tenir », restait donc à l'âge 2 **pour toujours** — 1 500 ticks, 120 bouches,
6 technologies, et les trois jalons de l'âge 2 tous remplis.

**La correction** (`placeableParks`, banc) : la porte compare le besoin au plus
petit de deux nombres — les parcs que la loi demande, et les parcs que la carte
accepte encore (cases libres autour des piles de bois, bâtiments et routes
exclus).

**Contrôle, avec puis sans la correction, même état et même joueur :**

| Question | Avec | Sans |
|---|---|---|
| Porte de l'âge 1 | **t95** | t95 |
| Âge 3 | **t187** | **jamais** |
| Bouches à la fin | **144** | 120 |
| Technologies | **8** | 6 |
| Parcs posés | 9 | 9 |
| Satisfaction minimale, 300 ticks après l'âge 3 | **92 %** | — |

Ce que le contrôle ne dit PAS : le rendu à l'écran, et si un humain trouve le
chemin aussi vite que le joueur automatique.

### Étape 3 — le bâtiment « dépôt » — **LIVRÉE (branche A : le dépôt crée le plafond)**

- Un bâtiment `depot`, à l'âge 1, qui **stocke toutes les ressources**.
- **État du stockage aujourd'hui**, lu et mesuré : la nourriture et l'eau sont
  plafonnées (`storage.ts`, base 600 + 600/400 par entrepôt) ; le **bois, la
  pierre et les planches n'ont AUCUN plafond**. La demande du propriétaire (« un
  dépôt pour les ressources, toutes les ressources ») n'a donc de sens que si on
  donne d'abord un plafond aux matériaux — sinon le dépôt n'ajoute rien.
- **Mesure du 14/12 (stocks maximum, joueur de référence, 1 500 ticks)** :

| Âge | Bois max | Pierre max | Planches max | Nourriture max |
|---|---|---|---|---|
| 1 | 76 | 75 | 0 | 212 |
| 2 | 330 | 268 | 177 | 711 |
| 3 | 898 | 243 | 258 | 1 264 |

- **Le choix qui bloque** : un dépôt qui ajoute de la **capacité** (comme
  l'entrepôt) exige un plafond de matériaux, et ce plafond change la partie.
  Avec une base de 100 bois + 100 par dépôt, l'âge 1 tient (76), l'âge 2 demande
  **3 dépôts** (330) et l'âge 3 en demande **9** (898) : c'est une décision de
  joueur à chaque âge, exactement le modèle Kingdom Reborn. Mais le joueur de
  référence (`playGame`) ne connaît pas les dépôts : il plafonnerait, gaspillerait
  son bois et **toutes les mesures du dépôt seraient à rejouer**.
- **Alternative mesurable** : le dépôt ajoute seulement de la capacité aux
  stocks déjà plafonnés (nourriture, eau) et devient plus tard le point de
  collecte spatial (étape 5). Plus petit, mais il ne fait pas « toutes les
  ressources » tant que les matériaux n'ont pas de plafond.
- Mesure d'acceptation, quelle que soit la branche : capacité avant/après, aucun
  stock perdu au retrait, dépôt mis au repos = capacité retirée, et les 9
  scénarios rejoués avec leur date.

**Livré le 14/12 (branche A, choisie par le propriétaire)** :

- Loi : `materialCapacity(state)` = `materialBaseCapacity` (150) + 150 par
  dépôt opérationnel, un seul plafond pour bois, pierre et planches
  (`domain/storage/storage.ts`). `clampStorage` écrête les trois et rapporte
  leur débordement ; le plafond se lit dans `state.rules.storage`, donc une
  difficulté peut le changer et une sauvegarde n'a pas besoin de migration.
- Contenu : `depot` (Dépôt), âge 1, **5 bois**, ne produit rien, n'emploie
  personne (`content/buildings.ts`), dans la palette (section industrie), avec
  son texte de carte, son glyphe CSS et sa forme 3D.
- Joueur de référence : quand le bois touché son plafond, il pose un dépôt
  (plafond de 20), **avant** l'entrepôt (`tests/selfplay.governor.ts`).
- Mesure : les **9 scénarios** passent (mêmes valeurs qu'avant : age2 t107 pop
  50, age3 t187 pop 60), la porte de l'âge 1 reste à **t61**, et la sonde
  `after-door --houses 32` montre le joueur posant **6 dépôts** (2 à l'âge 2,
  4 à l'âge 3) avec un pic de bois à **932** — donc plafond vivant, pas décoratif.
- Vérification : `tsc` 0, `eslint` 0, unit **492 passés / 10 sautés** (dont deux
  gardes neuves : écrêtage + perte du plafond quand le dépôt est au repos),
  scénarios **9/9**, `test:audit` **0 trouvaille**, `build` 169,73 kB.
- Limite dite : le plafond de 150 est une valeur de départ ; elle est mesurée
  contre les stocks des trois âges (76 / 331 / 932) mais aucun humain n'a joué
  le dépôt à la main.

**Contrôle de l'étape 3 (2026-12-14)** — huit questions, mesurées :

| Question | Réponse mesurée |
|---|---|
| Plafond sans dépôt | **150**, la constante lue |
| Un dépôt en chantier compte-t-il ? | **non** : plafond 150 tant qu'il n'est pas opérationnel |
| Après ses 2 ticks de chantier | **300** (150 + 150) |
| L'écrêtage perd-il le surplus des trois ? | oui : 500 → 300 avec **200** perdus sur chacun, et les trois sont rapportés |
| Un dépôt mis au repos | plafond **150** dès le tick suivant |
| Après sauvegarde / rechargement | plafond **150** puis 300 selon l'état des dépôts : il est DÉRIVÉ, jamais sauvegardé |
| Une sauvegarde ancienne à 900 | ramenée à **150** au premier tick, sans erreur |
| Le contenu | âge **1**, **5 bois**, 0 pierre, 0 emploi, présent dans la palette |

Ce que le contrôle ne dit PAS : à quoi ressemblent la carte de palette, l'icône
et la forme 3D du dépôt. Aucun œil ne les a vus, et le plafond ne s'affiche
peut-être nulle part dans le HUD — à vérifier à l'écran.

### Étape 4 — le manœuvre — **LIVRÉE (2026-12-15)**

- Les mains que l'affectation laisse sans poste (et que les porteurs ne prennent
  pas) forment un pool de manœuvres : `domain/jobs/manoeuvres.ts`.
- **Une seule loi, aucun état neuf** : `freeHands` lit les drapeaux `staffed`
  que `staffingDecision` (via `assignJobs`) a écrits au tick précédent, comme
  `spareWorkers` du HUD. Il n'y a pas de seconde affectation.
- **Le pool est borné** : un chantier prend **un** manœuvre, et le pool entier
  s'arrête à `MANOEUVRE_POOL_MAX = 4`. Zéro chantier → zéro manœuvre.
- **Effet** : un manœuvre double la cadence de son chantier (1 → 2 ticks par
  tick). Un chantier de 2 ticks tenu par un manœuvre finit en **1 tick** ; sans
  manœuvre, rien ne change (1 tick par tick, 2 ticks au total).
- L'ordre des chantiers servis est l'ordre canonique des identifiants, déjà
  celui de `advanceConstruction` : le résultat est déterministe.

**Mesuré le 15/12 :**

| Question | Réponse mesurée |
|---|---|
| Chantier sans main libre | **2 ticks** (inchangé) |
| Chantier avec une main libre | **1 tick** |
| 4 chantiers, 5 mains libres | pool **4** (un par chantier) |
| 6 chantiers, 20 mains libres | pool **4** (plafond) |
| 4 chantiers, 2 mains libres | pool **2** |
| Zéro chantier | pool **0** (aucun bras immobilisé) |

**Ce que le jeu donne, re-daté :**

| Ligne | Avant | Après |
|---|---|---|
| Contrat de session, porte de l'âge 1 (carte livrée) | t95 | **t48** (43 bouches) |
| Contrat de session, échéance | 100 (promesse d'une saison abandonnée) | **60** (la promesse d'une saison tient de nouveau) |
| Banc `ai-age1` | porte t41 | **porte t39** (24 bouches, satisfaction min 88 %, bois 26 → 143) |
| Sonde `after-door --houses 32` | âge 1 t1→t56, âge 2 t57→t144, âge 3 t145 | **t1→t48, t49→t133, t134→t1500** (192 bouches, 103 bâtiments, 44 postes staffés, satisfaction min 90 % à l'âge 3) |
| Scénarios (`test:scenarios`) | 9/9, `balanced` t50, `age2` t107, `age3` t187 | **9/9, mêmes dates** (scripts à tick fixe) |
| Unités | 492 passés / 10 sautés | **497 passés / 10 sautés** (+5 gardes du pool) |

**Gardes de banc re-datées avec leur cause (toutes : un chantier finit un tick
plus tôt) :**

| Garde | Mesure avant | Mesure après |
|---|---|---|
| Step107 (réveil de la chaîne) | outils 0 / 0, réveil 0.630, eau 4.125 / 1.633 | **outils 20 / 0**, réveil 0.970 contre livré 0.597, eau 2.111 / 1.342 |
| Step108 (colony-first) | colonyFirst devant (0.636 > 0.620) | **colonyFirst derrière** (0.587 < 0.597), même ladder 0 / 0 |
| Step113 (joueur enseigné) | 0.620 livré, enseigné derrière, âge 2, 0 étage | **livré 0.620, enseigné devant 0.960**, âge 3, 144 étages |
| Step114 (lecture) | lecture derrière sur `mirror`, moyenne 0.593 < 0.62 | **`mirror` bascule vers la lecture** (0.970 > 0.587), moyenne 0.802 > 0.796, `base` et `far` inchangés |
| Step115 (hiérarchie) | moyenne 0.798 < 0.810 | **moyenne 0.726 > 0.719** (`base` et `mirror` à égalité, `far` 0.860 contre 0.840) |
| Step085 (bandes) | 827 / 70 / 211, dernier 1500 / 1480 / 1500, 4 ateliers éveillés | **847 / 77 / 248**, dernier 1497 / 1495 / 1494, **0 atelier éveillé sur 4** au plafond (430 bouches) |

**Limites dites :** l'étape 5 (le transport des matériaux vers le chantier)
reste à faire et demande une décision du propriétaire sur la règle D3 ; le
« porter ce qui manque » n'existe donc pas encore, seul le construire existe.
Le HUD dit toujours « N sans poste » et ne nomme pas les manœuvres. Le rendu à
l'écran n'a pas été vu.

### Étape 4-bis — le panneau nomme les manœuvres — **LIVRÉE (2026-12-15)**

- `ColonyStats.manoeuvres` : lu par `manoeuvreCount(state)`, la même loi que le
  tick, jamais une seconde lecture (`application/queries/stats/types.ts` +
  `readers.ts`).
- Cockpit (`workforceLine`, `app/ui/copy/workforce.ts`) : « N manœuvres » quand
  des manœuvres travaillent ; les autres mains libres restent « N sans poste ».
  Sans manœuvre : « sans poste » comme avant.
- Panneau joueur (`manoeuvreHandsLine`, `app/ui/copy/player.ts`, lu par
  `workerDetail` dans `shared/player/view.ts`) : « N manœuvres » à la place de
  « N sans poste » quand des manœuvres travaillent.
- Mesure : le texte est celui que le tick lit (aucune seconde lecture) ; le
  rendu à l'écran n'a pas été vu. Exemple de ligne : `12 / 14 occupés ·
  2 manœuvres · 1 sans poste` (2 manœuvres sur 3 mains libres).

### Étape 5 — le transport des matériaux — **LIVRÉE (2026-12-15, règle 1)**

- **Règle 1 retenue par le propriétaire (15/12)** : le bâtiment est payé à la
  pose (D3 inchangée), un manœuvre amène les matériaux avant de construire ;
  sans manœuvre, le chantier attend.
- **Un chantier commence par du portage** : `createBuilding` donne
  `constructionTicksLeft = constructionTicks + MATERIAL_DELIVERY_TICKS (1)` = 3
  (`domain/building/building.ts`, constante privée depuis le ratchet d'exports).
- **Seul un manœuvre fait avancer son chantier** (`advanceConstruction`,
  `domain/simulation/tick.phases.ts`) :
  - tant que `constructionTicksLeft > constructionTicks`, il porte les
    matériaux (−1) ;
  - une fois portés, il construit à la cadence de l'étape 4 (−2 par tick) ;
  - sans manœuvre, le chantier attend (0 progression).
- **Le pool ne change pas** : 1 manœuvre par chantier, plafond 4, lu sur les
  drapeaux de `staffingDecision`.
- **Ouverture vide (`?empty=1`)** : elle livre **un colon fondateur** (sinon
  zéro manœuvre = aucun chantier ne démarre, aucune maison, aucune admission :
  l'ouverture était morte). La loi « sans manœuvre le chantier attend » reste
  pure, sans exception dans `advanceConstruction`.
- **Persistance** : aucun champ neuf (`constructionTicksLeft` porte les deux
  phases) ; une sauvegarde ancienne (chantier à 1 ou 2) reste valide.
- **Limites dites** : aucun stock par chantier (le prix est sorti du stock à la
  pose), et les routes ne changent pas la vitesse du portage.

**Ce que la loi donne, mesuré :**

| Ligne | Avant (étape 4) | Après (étape 5) |
|---|---|---|
| Chantier avec un manœuvre | 1 tick | **2 ticks** (portage puis construction) |
| Chantier sans manœuvre | 2 ticks | **attend** (0 progression) |
| Contrat de session, porte de l'âge 1 | t48 | **t95** |
| Contrat de session, échéance | 60 (« une saison ») | **95** (la promesse d'une saison ne tient plus, dit dans le test) |
| Banc `ai-age1` | porte t39 | **t49** (24 bouches, satisfaction min 84 %) |
| Sonde `after-door --houses 32` | âge 1 t1→t48, âge 2 t49→t133, âge 3 t134 | **âge 1 t1→t95 (porte t95), âge 2 t96→t186 (porte t101), âge 3 t187→t1500** (192 bouches, 106 bâtiments, 43 postes staffés, satisfaction min 90 % à l'âge 3) |
| Scénarios (`test:scenarios`) | 9/9, `balanced` t50, `age2` t107, `age3` t187 | **9/9, mêmes dates** (scripts à tick fixe) |
| Unités | 497 passés / 10 sautés | **497 passés / 10 sautés** |

**Gardes de banc re-datées avec leur cause (toutes : un chantier reprend deux
ticks sous un manœuvre) :**

| Garde | Mesure étape 4 | Mesure étape 5 |
|---|---|---|
| Step107 (réveil de la chaîne) | outils 20 / 0, réveil 0.630, eau 2.111 / 1.342 | **outils 0 / 0**, réveil 0.630 contre livré 0.602, eau **4.125 / 1.633** |
| Step108 (colony-first) | colonyFirst derrière (0.587 < 0.597) | **colonyFirst devant** (0.620 > 0.602) |
| Step113 (joueur enseigné) | livré 0.620, enseigné 0.960, âge 3, 144 étages | **livré 0.630, enseigné 0.620**, âge 2, 0 étage |
| Step114 (lecture) | `mirror` bascule vers la lecture, moyenne 0.802 > 0.796 | **`mirror` revient à l'écrit** (0.620 > 0.581), moyenne 0.671 < 0.693, `base` 0.593 < 0.620, `far` 0.840 = 0.840 |
| Step115 (hiérarchie) | moyenne 0.726 > 0.719 | **moyenne 0.798 < 0.810** (`base` 0.630 = 0.630, `mirror` 0.903 < 0.960, `far` 0.860 > 0.840) |
| Step085 (bandes) | 847 / 77 / 248, dernier 1497 / 1495 / 1494, 0 atelier éveillé sur 4 | **827 / 70 / 211**, dernier **1500 / 1480 / 1500**, **4 ateliers éveillés sur 4** au plafond |
| Parcs avant camp (Step127/128) | camps 2 et 3, parcs 53 et 54, caisse 782, repousse lue VRAIE | **camps 3 et 4, parcs 54 et 55, caisse 768, repousse lue FAUSSE** (le parc est encore un chantier au tick où il est posé) |

**Tests adaptés à la nouvelle loi (fixtures sans population ou sans main
libre)** : le helper `finishConstruction(state)` termine les chantiers des
fixtures qui ne mesurent pas la construction ; les fixtures dépendantes de
l'horloge (`deactivation`, `removal`, `population`, `overlay`) gardent leurs
ticks en terminant le chantier au tick 2 (`stepTicks(1)`, helper,
`stepTicks(n)`), comme le faisait l'ancienne loi. `conservation` retire le colon
fondateur pour éprouver le grenier d'une colonie sans habitant.

## 5. Ce qui est interdit pendant ce lot

- Une seconde loi de staffage : le pool de manœuvres se lit dans
  `staffingDecision`, jamais à côté.
- Un dépôt qui stocke sans que `storage.ts` le sache (capacité fantôme).
- Une étape livrée sans sa mesure : « fonctionne » n'est pas une preuve.

## 6. Vérification

Le même pipeline pour chaque étape livrée :

`npx tsc --noEmit` · `npx eslint .` · `npx vitest run` (unit) ·
`pnpm run test:scenarios` (9/9) · `pnpm run test:audit` (0 trouvaille) ·
`pnpm run build` · les bancs (`ai-age1`, `after-door`) datés avant/après.
